# CivicConnect — Trusted Backend Notification Trigger Specification

## 1. Architectural Security Principles

CivicConnect strictly enforces zero-trust client security:
1. **No Client-Side FCM Credentials:** The Flutter mobile application never stores, embeds, or accesses Firebase Cloud Messaging Server Keys or Google Cloud Service Account JSON keys.
2. **Citizen Mutation Boundary:** As enforced in [`firestore.rules`](../firestore.rules#L69-L70), citizens are granted read and create permissions for their own records, but updates are explicitly denied:
   ```firestore
   allow update: if false;
   allow delete: if false;
   ```
   Citizens cannot change complaint statuses or trigger notification events to themselves or other citizens.
3. **Privileged Server Execution:** Only authenticated municipal authorities or automated civic backend microservices (running with Firebase Admin SDK privileges) can update status fields in `/complaints/{complaintId}`.
4. **Trigger-Based Event Delivery:** Status change notifications are triggered exclusively by real, verified database update events on the backend.

---

## 2. Cloud Function Architecture & Specification

When municipal personnel update a complaint's status in Cloud Firestore, a Firebase Cloud Function triggers, verifies the event, queries the citizen's registered device tokens, and dispatches minimal, privacy-preserving FCM notifications.

### Event Definition
- **Trigger Type:** `functions.firestore.document('complaints/{complaintId}').onUpdate` (or Cloud Functions 2nd Gen `onDocumentUpdated`)
- **Monitored Fields:** `before.data().status` vs `after.data().status`
- **Recipient UID:** `after.data().citizenUid`
- **Token Query Path:** `/users/{citizenUid}/fcm_tokens`

### Privacy and Lock Screen Security
- Notification payload must not expose sensitive personal details (e.g. citizen home address, complainant contact info, or internal notes) on the device lock screen.
- Notification body contains minimal, clear civic information:
  - **Title:** `CivicConnect Grievance Update`
  - **Body:** `Your complaint reference #${shortId} status is now "${statusLabel}".`
  - **Data Payload:** `{"complaintId": complaintId, "status": newStatus}`
- Upon tap, the client application re-authenticates the request against Cloud Firestore using Firebase Authentication and current security rules before displaying details.

---

## 3. Reference Implementation: Cloud Function (Node.js / TypeScript)

The following reference implementation provides the production-ready trigger logic to deploy in Firebase Cloud Functions:

```typescript
import * as functions from 'firebase-functions/v2';
import * as admin from 'firebase-admin';

if (admin.apps.length === 0) {
  admin.initializeApp();
}

const db = admin.firestore();
const messaging = admin.messaging();

export const onComplaintStatusUpdated = functions.firestore.onDocumentUpdated(
  'complaints/{complaintId}',
  async (event) => {
    const beforeData = event.data?.before.data();
    const afterData = event.data?.after.data();
    const complaintId = event.params.complaintId;

    if (!beforeData || !afterData) return;

    // 1. Verify that status actually transitioned
    const oldStatus = beforeData.status;
    const newStatus = afterData.status;

    if (oldStatus === newStatus) {
      // Status did not change (e.g. metadata update); suppress notification
      return;
    }

    const citizenUid = afterData.citizenUid;
    if (!citizenUid) {
      console.warn(`Complaint ${complaintId} missing citizenUid.`);
      return;
    }

    // 2. Fetch authenticated citizen's registered FCM device tokens
    const tokensSnapshot = await db
      .collection('users')
      .doc(citizenUid)
      .collection('fcm_tokens')
      .get();

    if (tokensSnapshot.empty) {
      console.log(`No registered FCM device tokens for citizen ${citizenUid}.`);
      return;
    }

    const tokens: string[] = [];
    tokensSnapshot.forEach((doc) => {
      const data = doc.data();
      if (data && data.token) {
        tokens.push(data.token);
      }
    });

    if (tokens.length === 0) return;

    // 3. Construct minimal privacy-compliant payload
    const statusLabels: Record<string, string> = {
      submitted: 'Submitted',
      acknowledged: 'Acknowledged by Municipal Authority',
      in_progress: 'In Progress / Assigned for Inspection',
      resolved: 'Resolved by Field Team',
      rejected: 'Closed / Not Actionable',
    };

    const statusLabel = statusLabels[newStatus] || newStatus;
    const shortId = complaintId.length > 8 ? complaintId.substring(0, 8) : complaintId;

    const payload: admin.messaging.MulticastMessage = {
      tokens: tokens,
      notification: {
        title: 'CivicConnect Status Update',
        body: `Complaint #${shortId} status changed to: ${statusLabel}`,
      },
      data: {
        complaintId: complaintId,
        status: newStatus,
        updatedAt: new Date().toISOString(),
      },
      android: {
        priority: 'high',
        notification: {
          channelId: 'civicconnect_status_updates',
          clickAction: 'FLUTTER_NOTIFICATION_CLICK',
        },
      },
    };

    // 4. Send multicast notification
    const response = await messaging.sendEachForMulticast(payload);
    console.log(`Sent notification for ${complaintId}: ${response.successCount} succeeded, ${response.failureCount} failed.`);

    // 5. Clean up stale or unregistered FCM tokens
    const tokensToDelete: Promise<admin.firestore.WriteResult>[] = [];
    response.responses.forEach((res, index) => {
      if (!res.success && res.error) {
        const errorCode = res.error.code;
        if (
          errorCode === 'messaging/invalid-registration-token' ||
          errorCode === 'messaging/registration-token-not-registered'
        ) {
          const badToken = tokens[index];
          console.log(`Pruning stale FCM token: ${badToken}`);
          tokensToDelete.push(
            db
              .collection('users')
              .doc(citizenUid)
              .collection('fcm_tokens')
              .doc(badToken)
              .delete()
          );
        }
      }
    });

    if (tokensToDelete.length > 0) {
      await Promise.all(tokensToDelete);
    }
  }
);
```

---

## 4. Admin Dashboard Integration Point (Future Phase)

In the subsequent Administrative Dashboard phase:
1. Municipal officers authenticate via dedicated Authority credentials with custom claims (`role: 'authority'`).
2. Status progression calls a verified callable Cloud Function or updates the Firestore document with field assignment:
   - `status`: Updated to `acknowledged`, `in_progress`, or `resolved`.
   - `statusHistory`: Appends a new `ComplaintStatusEvent` object with authority ID and notes.
   - `resolutionEvidencePath`: Optional image path of the resolved problem.
3. The `onComplaintStatusUpdated` trigger immediately executes, ensuring immediate, genuine notification dispatch to the citizen.
