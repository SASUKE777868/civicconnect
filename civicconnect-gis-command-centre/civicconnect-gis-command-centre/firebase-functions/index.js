/**
 * CivicConnect Enterprise Server-Side Role & Rate-Limit Cloud Function
 *
 * Deploy with Firebase Blaze plan:
 *   firebase deploy --only functions
 *
 * Sets Firebase Auth Custom Claims (`role: 'field_officer' | 'muni_admin'`)
 * using server-side secret environment variables (`OFFICER_SECRET`, `ADMIN_SECRET`)
 * and enforces Firestore-backed per-UID rate limiting.
 */
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { onDocumentCreated, onDocumentUpdated } = require('firebase-functions/v2/firestore');
const admin = require('firebase-admin');
const crypto = require('crypto');

admin.initializeApp();
const db = admin.firestore();

const MAX_ATTEMPTS = 5;
const LOCKOUT_MS = 15 * 60 * 1000;
const DUPLICATE_RADIUS_METERS = 150;
const DUPLICATE_TEXT_THRESHOLD = 0.35;

const URGENT_TERMS = [
  'accident', 'sparks', 'shock', 'electrocution', 'fire', 'collapse', 'flood',
  'overflow', 'burst', 'emergency', 'dangerous', 'hospital', 'school', 'open manhole',
];

function haversineMeters(lat1, lon1, lat2, lon2) {
  const toRad = (deg) => (deg * Math.PI) / 180;
  const R = 6371000;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return 2 * R * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function tokenize(text) {
  return new Set(
    String(text || '')
      .toLowerCase()
      .replace(/[^a-z0-9\s]/g, ' ')
      .split(/\s+/)
      .filter((w) => w.length >= 3),
  );
}

function jaccardSimilarity(a, b) {
  const setA = tokenize(a);
  const setB = tokenize(b);
  if (setA.size === 0 || setB.size === 0) return 0;
  let inter = 0;
  for (const t of setA) {
    if (setB.has(t)) inter += 1;
  }
  const union = setA.size + setB.size - inter;
  return union === 0 ? 0 : inter / union;
}

function mapCategoryToDept(cat) {
  switch (String(cat || '').toLowerCase()) {
    case 'road_pothole': return 'Roads & Infrastructure';
    case 'garbage': return 'Sanitation';
    case 'water_supply': return 'Water Supply';
    case 'drainage': return 'Drainage';
    case 'street_light': return 'Electrical';
    case 'traffic': return 'Traffic Engineering';
    default: return 'Municipal General';
  }
}

function scorePriority(category, text, isUrgent) {
  const lower = String(text || '').toLowerCase();
  if (isUrgent || URGENT_TERMS.some((k) => lower.includes(k))) return 'Critical';
  if (category === 'water_supply' || category === 'drainage') return 'High';
  if (category === 'road_pothole' || category === 'street_light') return 'Medium';
  return 'Low';
}

function timingSafeMatch(input, secret) {
  if (!secret || typeof input !== 'string') return false;
  const a = Buffer.from(input.trim().toUpperCase());
  const b = Buffer.from(secret.trim().toUpperCase());
  if (a.length !== b.length) return false;
  return crypto.timingSafeEqual(a, b);
}

exports.verifyAndGrantPortalRole = onCall(
  { enforceAppCheck: true, secrets: ['OFFICER_SECRET', 'ADMIN_SECRET'] },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError('unauthenticated', 'Phone OTP sign-in is required.');
    }

    const uid = request.auth.uid;
    const { requestedRole, accessKey } = request.data || {};
    const rlRef = db.collection('auth_rate_limits').doc(uid);
    const now = Date.now();

    const rlSnap = await rlRef.get();
    const rl = rlSnap.exists ? rlSnap.data() : { attempts: 0, lockedUntil: 0 };

    if (rl.lockedUntil && rl.lockedUntil > now) {
      throw new HttpsError('resource-exhausted', 'Too many failed role verification attempts. Try again later.');
    }

    let claimRole = 'citizen';
    if (requestedRole === 'officer') {
      if (!timingSafeMatch(accessKey, process.env.OFFICER_SECRET)) {
        const nextAttempts = (rl.attempts || 0) + 1;
        await rlRef.set({
          attempts: nextAttempts,
          lockedUntil: nextAttempts >= MAX_ATTEMPTS ? now + LOCKOUT_MS : 0,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        throw new HttpsError('permission-denied', 'Invalid Officer Access Key.');
      }
      claimRole = 'field_officer';
    } else if (requestedRole === 'admin') {
      if (!timingSafeMatch(accessKey, process.env.ADMIN_SECRET)) {
        const nextAttempts = (rl.attempts || 0) + 1;
        await rlRef.set({
          attempts: nextAttempts,
          lockedUntil: nextAttempts >= MAX_ATTEMPTS ? now + LOCKOUT_MS : 0,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        throw new HttpsError('permission-denied', 'Invalid Administrator Access Key.');
      }
      claimRole = 'muni_admin';
    }

    await rlRef.set({ attempts: 0, lockedUntil: 0, updatedAt: admin.firestore.FieldValue.serverTimestamp() });
    await admin.auth().setCustomUserClaims(uid, { role: claimRole });
    await db.collection('users').doc(uid).set(
      { role: claimRole, updatedAt: admin.firestore.FieldValue.serverTimestamp() },
      { merge: true },
    );

    return { ok: true, role: claimRole };
  },
);

/**
 * Architecture Stage 4 -> 5 -> 6 -> 10:
 * Backend Server Business Logic + AI/ML Triage (Category, Duplicate Detection, Priority)
 * + Initial Citizen Notification on new complaint creation.
 */
exports.onComplaintCreated = onDocumentCreated('complaints/{complaintId}', async (event) => {
  const snap = event.data;
  if (!snap) return;
  const data = snap.data() || {};
  const complaintId = event.params.complaintId;
  const category = String(data.category || 'other').toLowerCase();
  const text = `${data.title || ''} ${data.description || ''}`;
  const priority = scorePriority(category, text, Boolean(data.isUrgent));
  const department = String(data.assignedDepartment || '').trim() || mapCategoryToDept(category);

  // Duplicate Detection against recent active complaints in same category
  let duplicateOf = null;
  let duplicateScore = 0;
  try {
    const recentSnap = await db
      .collection('complaints')
      .where('category', '==', category)
      .limit(40)
      .get();

    for (const other of recentSnap.docs) {
      if (other.id === complaintId) continue;
      const o = other.data() || {};
      if (o.status === 'resolved' || o.status === 'closed') continue;

      const sim = jaccardSimilarity(text, `${o.title || ''} ${o.description || ''}`);
      let near = false;
      if (
        typeof data.latitude === 'number' &&
        typeof data.longitude === 'number' &&
        typeof o.latitude === 'number' &&
        typeof o.longitude === 'number'
      ) {
        near = haversineMeters(data.latitude, data.longitude, o.latitude, o.longitude) <= DUPLICATE_RADIUS_METERS;
      }

      const score = near && sim >= 0.2 ? Math.min(0.99, 0.55 + sim * 0.45) : sim >= DUPLICATE_TEXT_THRESHOLD ? sim : 0;
      if (score > duplicateScore) {
        duplicateScore = Number(score.toFixed(2));
        duplicateOf = other.id;
      }
    }
  } catch {
    // Non-blocking duplicate lookup
  }

  await snap.ref.set(
    {
      assignedDepartment: department,
      aiPriority: priority,
      isUrgent: priority === 'Critical' || Boolean(data.isUrgent),
      ...(duplicateOf ? { duplicateOf, duplicateScore } : {}),
      aiAnalyzedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true },
  );

  // Stage 10: Dispatch initial Citizen Notification
  await db.collection('notifications').add({
    complaintId,
    citizenUid: String(data.citizenUid || ''),
    title: String(data.title || 'Civic Complaint'),
    status: 'Pending',
    message: duplicateOf
      ? `Complaint registered & flagged as possible duplicate of ${duplicateOf}. Routed to ${department}.`
      : `Complaint registered and routed to ${department} (${priority} priority).`,
    updatedBy: 'CivicConnect Backend',
    read: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
});

/**
 * Architecture Stage 7 -> 8 -> 9 -> 10:
 * Dispatches Citizen Status Notifications whenever Authority Dashboard / Field Team
 * updates complaint status (Verified, Assigned, In Progress, Resolved with Evidence, Confirmed).
 */
exports.onComplaintUpdated = onDocumentUpdated('complaints/{complaintId}', async (event) => {
  const before = event.data?.before?.data() || {};
  const after = event.data?.after?.data() || {};
  if (before.status === after.status) return;

  const complaintId = event.params.complaintId;
  const statusMap = {
    submitted: 'Pending',
    under_review: 'Verified',
    verified: 'Verified',
    assigned: 'Assigned',
    in_progress: 'In Progress',
    resolved: 'Resolved',
    closed: 'Confirmed',
  };
  const label = statusMap[String(after.status || '').toLowerCase()] || String(after.status || 'Updated');
  const hasEvidence = Boolean(after.resolutionEvidencePath || after.resolutionNotes);

  let message = `Your complaint status changed to "${label}".`;
  if (label === 'Verified') {
    message = 'Your complaint has been verified by the Authority Dashboard and queued for dispatch.';
  } else if (label === 'Assigned') {
    message = `Assigned to ${after.assignedWorker || after.assignedDepartment || 'Department Field Team'}.`;
  } else if (label === 'In Progress') {
    message = 'Department Field Team is actively working on your issue.';
  } else if (label === 'Resolved') {
    message = hasEvidence
      ? 'Issue resolved with field evidence! Please open CivicConnect to review and confirm.'
      : 'Issue marked resolved by municipal team. Please review and confirm.';
  } else if (label === 'Confirmed') {
    message = 'Thank you! Resolution has been confirmed by citizen and ticket is closed.';
  }

  await db.collection('notifications').add({
    complaintId,
    citizenUid: String(after.citizenUid || ''),
    title: String(after.title || 'Civic Complaint'),
    status: label,
    message,
    updatedBy: String(after.verifiedBy || after.assignedWorker || 'Authority Dashboard'),
    read: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
});
