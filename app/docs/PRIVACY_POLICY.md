# CivicConnect — Citizen Privacy Policy & Data Governance Specification

**Effective Date:** October 2026  
**Applicable Application:** CivicConnect Android Citizen Mobile App (`com.civicconnect.civicconnect_app`) and CivicConnect Municipal Operations Web Portal  
**Data Controller:** CivicConnect Municipal Grievance Redressal Administration  

---

## 1. Executive Summary & Purpose
CivicConnect is an authentic civic technology platform designed to facilitate transparent reporting, jurisdictional routing, and verifiable resolution of public municipal issues (such as road damage, solid waste accumulation, water supply interruptions, drainage overflows, and street lighting failures).

This Privacy Policy explains what personal and device data CivicConnect collects, why it is needed, how it is processed and secured, with whom it is shared, and how citizens can review, modify, or permanently delete their personal records.

---

## 2. Information We Collect and Purpose of Processing

### A. Phone Number & Authentication Data
- **Collected Information:** Citizen mobile phone number and SMS verification codes.
- **Purpose:** Secure, non-reusable citizen authentication via Firebase Phone Authentication OTP. Protects municipal authorities from spam grievances and automated bot attacks.
- **Storage:** Securely managed by Firebase Authentication (`civiccoonect`).

### B. Citizen Profile Details
- **Collected Information:** Citizen Full Name, optional email address, and preferred application language.
- **Purpose:** Displaying citizen contact identity to authorized municipal field officers for on-site grievance verification and sending grievance status updates.
- **Storage:** Stored in Cloud Firestore under document `users/{citizenUid}`. Protected by Firestore security rules preventing unauthorized reads by other citizens.

### C. Precise and Approximate Location Data
- **Collected Information:** Geographic latitude, longitude, reverse-geocoded street address, ward, and zone.
- **Purpose:** Geotagging the physical site of the civic grievance to dispatch maintenance crews and determine administrative local authority jurisdiction (Urban Local Bodies).
- **Collection Timing:** Collected exclusively when the citizen actively reports an issue or clicks "Detect Current Location". CivicConnect does **not** track citizen background location when the app is closed.

### D. Photographic Evidence
- **Collected Information:** Photographs taken via camera or chosen from device gallery documenting the reported municipal defect.
- **Purpose:** Providing objective visual evidence for municipal engineers to assess damage severity and formulate work orders.
- **Storage:** Uploaded to private Firebase Storage bucket `complaint_images/{citizenUid}/`. Protected by Storage rules requiring authentication. Never publicly indexed.

### E. Device & Push Notification Tokens (FCM)
- **Collected Information:** Firebase Cloud Messaging (FCM) registration tokens and operating system notification identifiers.
- **Purpose:** Dispatching real-time push notification alerts to the citizen when an officer updates grievance progress (e.g., "Assigned", "In Progress", "Resolved").

---

## 3. Data Safety Declaration (Google Play Compliance)

| Data Category | Data Element | Required / Optional | Collected or Shared? | Ephemeral or Stored? | Encryption in Transit? | Purpose |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Location** | Approximate & Precise Location | Required for Geotagged Complaints | Collected (Not Shared with Third Parties) | Stored with Complaint | Yes (HTTPS / TLS 1.3) | Civic issue localization and routing |
| **Personal Info** | Phone Number | Required for SMS OTP | Collected | Stored in Firebase Auth | Yes (HTTPS / TLS 1.3) | Identity verification & account login |
| **Personal Info** | Name | Optional / Profile | Collected | Stored in Firestore | Yes (HTTPS / TLS 1.3) | Authority contact & redressal tracking |
| **Photos & Videos** | Evidence Images | Optional / Strongly Recommended | Collected | Stored in Cloud Storage | Yes (HTTPS / TLS 1.3) | Grievance evidence & repair verification |
| **Device Identifiers** | FCM Registration Token | Optional / System | Collected | Stored in Firestore | Yes (HTTPS / TLS 1.3) | Real-time status update push alerts |

---

## 4. Third-Party Services and Sub-Processors
CivicConnect relies exclusively on trusted Google Cloud / Firebase infrastructure for canonical data storage:
- **Firebase Authentication:** Phone OTP and secure token issuance.
- **Cloud Firestore:** Relational grievance records, status history, and profiles.
- **Cloud Storage for Firebase:** Encrypted photographic evidence storage.
- **Firebase Cloud Messaging:** Status transition notifications.

CivicConnect does **not** sell, rent, monetize, or transfer citizen data to commercial advertising networks, data brokers, or private marketing firms. Data is accessible solely to authorized municipal administrative staff and designated field engineers.

---

## 5. Security & Protection Measures
- **Least-Privilege Authorization:** Enforced through declarative Firebase Security Rules. Citizens cannot read or alter complaints belonging to others.
- **Immutable Status Audit Trail:** All authority status changes and officer reassignments append to an immutable chronological log (`statusHistory`).
- **Network Encryption:** All communications between mobile apps, web consoles, and Firebase backends are strictly encrypted via TLS 1.3 over HTTPS.
- **Local Resilience:** Sensitive local caches on device use sandboxed OS storage (`shared_preferences`).

---

## 6. Citizen Rights & Account Deletion Policy
Citizens retain full statutory control over their information:
1. **Access and Portability:** Citizens can view all active and historical grievances submitted under their account in the *My Reports* screen.
2. **Account Deletion:** Citizens can request permanent deletion of their profile and authentication credentials by navigating to **Profile → Delete Account** in the mobile app, or by submitting a formal request to municipal grievance administrators.
3. **Data Retention:** Following account deletion, personal identifiers in the `users` collection are permanently purged. Anonymized civic maintenance records (e.g., date a road was resurfaced) may be preserved in municipal engineering archives to satisfy statutory public works accounting obligations.

---

## 7. Contact Information
For privacy inquiries, grievance audits, or data rights requests:
- **CivicConnect Municipal Administration Office**
- **National Civic Grievance Helpline:** `1913`
- **Email:** `privacy@civicconnect.gov.in`
