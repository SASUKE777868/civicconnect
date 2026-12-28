import { addDoc, collection, serverTimestamp } from 'firebase/firestore';
import { db } from '../firebase';
import { mapCategoryToDept, type Issue, type IssueStatus, type Priority } from '../types/civic';

/**
 * CivicConnect Backend Business Logic & AI/ML Pipeline Module
 *
 * Implements the layered System Architecture flow:
 * Citizen -> App/Web -> Auth -> Backend Server (Business Logic) ->
 * Database & Storage -> AI/ML Module (Category, Duplicate Detection, Priority) ->
 * Authority Dashboard (Verify, Assign, Update Status) ->
 * Department / Field Team -> Resolution (+ Evidence) -> Notification -> Citizen (Track / Confirm)
 */

const DUPLICATE_RADIUS_METERS = 150;
const DUPLICATE_TEXT_THRESHOLD = 0.35;

const URGENT_KEYWORDS = [
  'accident',
  'sparks',
  'shock',
  'electrocution',
  'fire',
  'collapse',
  'flood',
  'overflow',
  'burst',
  'emergency',
  'dangerous',
  'hospital',
  'school',
  'open manhole',
  'live wire',
];

const CATEGORY_SIGNALS: ReadonlyArray<{ category: string; deptLabel: string; keywords: string[] }> = [
  {
    category: 'road_pothole',
    deptLabel: 'Road / Infrastructure',
    keywords: ['pothole', 'road', 'asphalt', 'crack', 'footpath', 'pavement', 'highway', 'tar', 'pit'],
  },
  {
    category: 'garbage',
    deptLabel: 'Sanitation',
    keywords: ['garbage', 'trash', 'waste', 'dump', 'bin', 'rubbish', 'stink', 'litter', 'sweeping'],
  },
  {
    category: 'water_supply',
    deptLabel: 'Water Supply',
    keywords: ['water', 'pipe', 'leak', 'drinking', 'tap', 'supply', 'pipeline', 'pressure', 'tank'],
  },
  {
    category: 'drainage',
    deptLabel: 'Drainage',
    keywords: ['drain', 'drainage', 'sewage', 'gutter', 'manhole', 'clogged', 'waterlogging', 'stormwater'],
  },
  {
    category: 'street_light',
    deptLabel: 'Electrical',
    keywords: ['light', 'streetlight', 'lamp', 'pole', 'dark', 'wire', 'electric', 'sparks', 'bulb'],
  },
  {
    category: 'traffic',
    deptLabel: 'Road / Infrastructure',
    keywords: ['traffic', 'signal', 'zebra', 'junction', 'congestion', 'barricade', 'signboard'],
  },
];

export interface AiTriageResult {
  suggestedCategory: string;
  suggestedDeptLabel: string;
  department: string;
  priority: Priority;
  confidencePercent: number;
  urgentReason?: string;
}

export interface DuplicateMatch {
  complaintId: string;
  title: string;
  score: number;
  distanceMeters?: number;
  reason: string;
}

export function haversineMeters(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const R = 6371000;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return 2 * R * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function tokenize(text: string): Set<string> {
  return new Set(
    text
      .toLowerCase()
      .replace(/[^a-z0-9\s]/g, ' ')
      .split(/\s+/)
      .filter((w) => w.length >= 3),
  );
}

export function jaccardSimilarity(a: string, b: string): number {
  const setA = tokenize(a);
  const setB = tokenize(b);
  if (setA.size === 0 || setB.size === 0) return 0;
  let inter = 0;
  for (const tok of setA) {
    if (setB.has(tok)) inter += 1;
  }
  const union = setA.size + setB.size - inter;
  return union === 0 ? 0 : inter / union;
}

/**
 * AI/ML Module: Category Suggestion + Priority Classification.
 */
export function runAiTriage(description: string): AiTriageResult {
  const lower = description.toLowerCase();
  let bestCat = 'road_pothole';
  let bestDeptLabel = 'Road / Infrastructure';
  let bestHits = 0;

  for (const entry of CATEGORY_SIGNALS) {
    const hits = entry.keywords.reduce((acc, kw) => (lower.includes(kw) ? acc + 1 : acc), 0);
    if (hits > bestHits) {
      bestHits = hits;
      bestCat = entry.category;
      bestDeptLabel = entry.deptLabel;
    }
  }

  const urgentHit = URGENT_KEYWORDS.find((kw) => lower.includes(kw));
  let priority: Priority = 'Medium';
  if (urgentHit) {
    priority = 'Critical';
  } else if (bestCat === 'water_supply' || bestCat === 'drainage') {
    priority = 'High';
  } else if (bestHits === 0) {
    priority = 'Low';
  }

  const confidencePercent = bestHits === 0 ? 74 : Math.min(99, 82 + bestHits * 6);

  return {
    suggestedCategory: bestCat,
    suggestedDeptLabel: bestDeptLabel,
    department: mapCategoryToDept(bestCat),
    priority,
    confidencePercent,
    urgentReason: urgentHit ? `Safety hazard keyword detected: "${urgentHit}"` : undefined,
  };
}

/**
 * AI/ML Module: Duplicate Detection using spatial proximity (<= 150m GPS)
 * + category alignment + Jaccard text similarity.
 */
export function detectDuplicateComplaint(
  candidate: {
    description: string;
    category: string;
    latitude?: number;
    longitude?: number;
    ward?: string;
  },
  existing: Issue[],
): DuplicateMatch | null {
  let best: DuplicateMatch | null = null;

  for (const row of existing) {
    if (row.status === 'Confirmed' || row.status === 'Resolved') continue;
    const sameCategory = row.category.toLowerCase() === candidate.category.toLowerCase();
    const textSim = jaccardSimilarity(candidate.description, `${row.title} ${row.description}`);

    let dist: number | undefined;
    if (
      candidate.latitude != null &&
      candidate.longitude != null &&
      row.latitude != null &&
      row.longitude != null
    ) {
      dist = Math.round(
        haversineMeters(candidate.latitude, candidate.longitude, row.latitude, row.longitude),
      );
    }

    const nearByGps = dist != null && dist <= DUPLICATE_RADIUS_METERS;
    const sameWard =
      Boolean(candidate.ward) &&
      row.ward.toLowerCase() === candidate.ward!.toLowerCase();

    let score = 0;
    let reason = '';

    if (sameCategory && nearByGps && textSim >= 0.2) {
      score = Math.min(0.99, 0.55 + textSim * 0.45);
      reason = `Same category within ${dist}m GPS (${Math.round(score * 100)}% match)`;
    } else if (sameCategory && textSim >= DUPLICATE_TEXT_THRESHOLD && sameWard) {
      score = Math.min(0.95, 0.45 + textSim * 0.5);
      reason = `Similar report in ${row.ward} (${Math.round(score * 100)}% match)`;
    } else if (nearByGps && sameCategory) {
      score = 0.72;
      reason = `Active ${row.department} ticket only ${dist}m away`;
    }

    if (score > 0 && (!best || score > best.score)) {
      best = {
        complaintId: row.id,
        title: row.title,
        score: Number(score.toFixed(2)),
        distanceMeters: dist,
        reason,
      };
    }
  }

  return best;
}

/**
 * Notification Dispatch Stage:
 * Writes a structured status update to Firestore `notifications` collection so
 * both the Android App and Web Citizen Portal receive live updates.
 */
export async function dispatchStatusNotification(params: {
  complaintId: string;
  citizenUid: string;
  title: string;
  status: IssueStatus;
  message: string;
  updatedBy: string;
}): Promise<void> {
  if (!db || !params.complaintId) return;
  try {
    await addDoc(collection(db, 'notifications'), {
      complaintId: params.complaintId,
      citizenUid: params.citizenUid || '',
      title: params.title,
      status: params.status,
      message: params.message,
      updatedBy: params.updatedBy,
      read: false,
      createdAt: serverTimestamp(),
    });
  } catch {
    // Non-blocking: notification failure must never block status transition
  }
}
