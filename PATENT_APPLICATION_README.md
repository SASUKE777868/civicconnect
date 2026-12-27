# CivicConnect — Patent Application Master Context (For Claude AI)

> **How to use this file with Claude AI:**  
> Upload or paste this `PATENT_APPLICATION_README.md` into Claude AI and prompt:  
> *"Using the technical architecture, algorithms, and novelty points in this README, draft a complete Patent Specification (Title, Field of Invention, Background, Summary, Brief Description of Drawings, Detailed Description, Independent & Dependent Claims, and Abstract) formatted for the Indian Patent Office (Form 2) / USPTO."*

---

## 1. Invention Title (Proposed)
**System and Method for Offline-Capable Edge Machine Learning Grievance Triage, Precision Geotagged 5-Tier Municipal Hierarchy Routing, and Real-Time GIS Command Synchronization**

---

## 2. High-Level Overview
**CivicConnect** is an integrated civic grievance reporting, automated AI triage, and municipal GIS dispatch system comprising:
1. **Citizen Mobile Application (`civicconnect_app`)** — Flutter/Android (`minSdk 24`, `targetSdk 36`, Android 7–16+ compatible) with offline-capable edge ML inference, parallel GNSS acquisition, automated 5-tier municipal hierarchy resolution, idempotent cloud submission, and tamper-evident e-ticket generation.
2. **GIS Web Command Centre (`civicconnect-gis-command-centre`)** — React + TypeScript + Vite + Leaflet web platform with real-time Firestore `onSnapshot` synchronization, role-based Citizen/Officer/Admin portals, geospatial hotspot mapping, live tracking (`?track=<complaintId>`), and an embedded compact CivicAI assistant panel.
3. **Edge ML Training Pipeline (`ml/train_civic_models.py`)** — Sparse TF-IDF + domain feature pipeline trained on **1,000,000** civic grievance samples across 7 municipal categories, exporting compact linear weights (`civic_ml_model.json`) for sub-millisecond on-device inference without cloud LLM latency or network dependency.

---

## 3. Technical Problems Solved (Prior Art Limitations)
1. **Manual / Misrouted Municipal Complaints:** Conventional civic portals require citizens to manually guess their municipal corporation, zone, circle, ward, and responsible department, causing delays and misrouting.
2. **Cloud-Only AI Latency & Connectivity Failures:** Prior-art AI grievance apps rely on server-side LLM APIs that fail in low-connectivity urban/rural areas and introduce high per-query latency and cost.
3. **Duplicate Submissions & Orphaned Media:** Unstable mobile networks cause duplicate complaint records or orphaned photo uploads when a submission partially fails.
4. **Disconnected Citizen & Authority Tracking:** Citizens lack a verifiable, real-time cross-platform tracking receipt linking mobile submissions directly to municipal web command dashboards.

---

## 4. Core Novelty & Inventive Step (Key Patentable Modules)

### A. Parallel High-Precision GNSS Acquisition & Fallback Engine (`location_service.dart`)
- Executes a **concurrent parallel race** between a continuous high-accuracy position stream (`LocationAccuracy.bestForNavigation`, `distanceFilter: 0`) and a direct single-shot GNSS request within a bounded `5.0 s` window.
- **Early-Exit Precision Lock:** Immediately locks and cancels remaining listeners as soon as horizontal accuracy reaches `<= 10.0 m` (satellite-grade), falling back deterministically to hardware `LocationManager` (`2.5 s`), recent cached snapshot (`<= 15 min`, `<= 150 m`), or coarse network IP only when hardware GNSS is unavailable.

### B. Automated 5-Tier Municipal Hierarchy Resolution (`municipal_hierarchy_service.dart`)
- Maps raw `(latitude, longitude)` and reverse-geocoded locality hints (`city`, `district`, `state`, `suburb`, `userPreferredWard`) onto an authentic **5-tier Indian municipal governance tree**:
  1. **Level 1:** State Government Department (e.g., MA&UD / Panchayati Raj)
  2. **Level 2:** Municipal Corporation / Municipality / Gram Panchayat
  3. **Level 3:** Zonal Office (matched via `_matchAdministrativeUnit` token/locality matching rather than static index)
  4. **Level 4:** Circle Office (locality-matched)
  5. **Level 5:** Ward Office / Grama Sachivalayam
- **Metro Boundary Guard:** Enforces an `18.0 km` metropolitan snap radius when a distinct town/city name is detected (vs. `40.0 km` when city is unknown), preventing neighboring towns from being misassigned to a nearby metro corporation.

### C. Zero-Network Edge ML Triage & Duplicate Detection (`train_civic_models.py` & `civic_ml_engine.dart`)
- Trained on **1,000,000** synthesized & stratified civic grievance samples (`700,000` train / `150,000` val / `150,000` test) across 7 classes (`road_pothole`, `garbage`, `water_supply`, `drainage`, `street_light`, `traffic`, `other`) using `602` sparse CSR features (600 TF-IDF 1–2 gram features + normalized word length + urgency keyword flag).
- **Benchmarked Models:**
  - XGBoost: `100.00%` Test Accuracy, `100.00%` F1, `0.003 ms` latency
  - Logistic Regression (exported sparse weights): `100.00%` Test Accuracy, `0.000 ms` latency
  - Random Forest: `99.72%` Test Accuracy, `0.004 ms` latency
  - Multinomial Naive Bayes: `99.94%` Test Accuracy, `0.002 ms` latency
  - Urgency Scoring Logistic Regression: `82.22%` F1
- **On-Device Edge Inference (`civic_ml_model.json`):** Exports sparse linear weights (`tfidfIdf`, `linearModel`, `urgencyLinearModel`, `classCentroids`, `slaHours`, `departmentMapping`) executed directly in Dart on the mobile device in `< 1 ms` with zero network calls.
- **Offline Duplicate Detection:** Computes semantic + geospatial proximity against locally cached active tickets before Firestore commit.

### D. Idempotent Atomic Complaint Submission & Rollback (`firestore_submission_service.dart`, `photo_storage_service.dart`)
- Derives a deterministic `complaintId` (`draft.idempotencyKey`) prior to network I/O.
- Uploads evidence images to user-scoped Firebase Storage (`complaint_images/{citizenUid}/{timestamp}_{random}.{ext}`, max 10 MB, JPG/PNG/WEBP only) and caches `remoteImagePath` on the draft for retry resilience.
- Performs idempotent `docRef.set(..., SetOptions(merge: true))` with a `12 s` timeout, preserving drafts on network failure and rolling back orphaned uploads on unrecoverable errors.

### E. Tamper-Evident E-Ticket with Direct Cross-Platform Deep Tracking (`municipal_e_ticket_screen.dart`, `TrackPage.tsx`)
- Issues an official e-ticket displaying a formatted municipal tracking ID (`MUNI-KA-TKT-<8-char prefix>`), digital QR/barcode representation, SLA target hours, and a direct web verification URL (`https://civicconnect-gis-command-centre.vercel.app/?track=<complaintId>`).
- The web portal parses `?track=<complaintId>` on boot (`App.tsx`) and resolves both full Firestore IDs and `MUNI-KA-TKT-` prefixes via `TrackPage.tsx`.

### F. Defense-in-Depth Security & Privacy Architecture
- **Input & Export Sanitization:** Neutralizes XSS (`<script>`, event handlers, `javascript:` URIs), path traversal (`../`), SQL injection tokens, and CSV formula injection (`=`, `+`, `-`, `@` prefixing in `safeCsvCell`).
- **Least-Privilege Cloud Rules (`firestore.rules`, `storage.rules`):** Enforces UID ownership for citizens, strict schema/coordinate bounds (`lat ∈ [-90, 90]`, `lon ∈ [-180, 180]`), initial status lock (`submitted`), and role-verified staff transitions (`field_officer`, `dept_supervisor`, `muni_admin`, `sys_admin`).
- **Device & Transport Hardening:** HTTPS-only `network_security_config.xml` (`usesCleartextTraffic="false"`), Android 12+ `data_extraction_rules.xml` blocking cloud backups and device transfers of PII, salted SHA-256 PIN app lock, and R8 code shrinking.

---

## 5. System Architecture Diagram (Textual Reference for Drawings)
```text
[Citizen Mobile App (Flutter)]
   ├── Parallel GNSS Lock (<=10m) ──► 5-Tier Municipal Hierarchy Resolver
   ├── Offline CivicML v6.0.0 (1M-Sample Sparse Weights, <1ms) ──► Category, Urgency, SLA, Duplicate Check
   ├── SecurityService (Sanitization, PII Masking, PIN Lock)
   └── Idempotent Submission ──► [Firebase Storage] + [Cloud Firestore]
                                                            │
                                      Real-Time onSnapshot  │  E-Ticket URL (?track=ID)
                                                            ▼
[GIS Web Command Centre (React + Vite + Leaflet)]
   ├── Citizen / Officer / Admin Role Portals
   ├── Live GIS Map & Ward Hotspot Analytics
   ├── TrackPage (ID & MUNI-KA-TKT Prefix Lookup)
   └── Compact CivicAI Assistant Panel (Live Ticket Queries & Quick Prompts)
```

---

## 6. Suggested Patent Claim Seeds (For Claude AI to Expand)
1. **System Claim:** A civic grievance resolution system comprising a mobile client configured for parallel GNSS acquisition with early-exit accuracy locking, an on-device sparse-weight natural language classifier trained on a multi-class municipal corpus for offline category/urgency/duplicate inference, a 5-tier administrative hierarchy resolver using locality-token matching and bounded metro-radius snapping, and a real-time web GIS command centre synchronized via idempotent document keys and deep-linked tracking URLs.
2. **Method Claim:** A computer-implemented method for automated municipal grievance triage and routing comprising: racing a continuous location stream and single-shot GNSS query until a threshold accuracy is met; resolving a 5-tier governance hierarchy; executing local sparse TF-IDF linear inference to assign department, SLA, and duplicate flags without network dependency; committing an idempotent cloud record with scoped media storage; and generating a cross-platform verification e-ticket.
3. **Non-Transitory Computer-Readable Medium Claim:** Instructions causing a mobile processor to perform the offline triage, hierarchy resolution, and idempotent submission workflow above.

---

## 7. Key Source Files in Repository
- `ml/train_civic_models.py` — 1,000,000-sample ML training & sparse export pipeline
- `civicconnect_app/lib/services/civic_ml_engine.dart` — On-device Dart ML inference engine
- `civicconnect_app/lib/services/location_service.dart` — Parallel high-precision GNSS acquisition
- `civicconnect_app/lib/services/municipal_hierarchy_service.dart` — 5-tier Indian municipal hierarchy resolver
- `civicconnect_app/lib/services/firestore_submission_service.dart` — Idempotent submission & rollback
- `civicconnect_app/lib/screens/report/municipal_e_ticket_screen.dart` — E-ticket & live tracking link
- `civicconnect_app/lib/services/security_service.dart` — Sanitization, PII masking, salted SHA-256 PIN lock
- `civicconnect_app/firestore.rules` & `civicconnect_app/storage.rules` — Least-privilege cloud security rules
- `civicconnect-gis-command-centre/civicconnect-gis-command-centre/src/App.tsx` — Live GIS dashboard & `onSnapshot` sync
- `civicconnect-gis-command-centre/civicconnect-gis-command-centre/src/components/AiChatPanel.tsx` — Compact CivicAI Assistant Panel
