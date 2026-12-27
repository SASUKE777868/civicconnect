# 👥 CivicConnect — Team-Wise Commits & Contribution Document (4 Students)

> **Project:** CivicConnect — AI-Powered Smart Civic Grievance Redressal & GIS Command Centre  
> **Repository:** https://github.com/SASUKE777868/civicconnect (`production` branch)  
> **Live Portal:** https://civicconnect-gis-command-centre.vercel.app  
> **Project Guide:** [@suchandika](https://github.com/suchandika)  

---

## 1. Team Summary Matrix

| # | Student Name | GitHub Handle | Primary Role & Ownership | Key Repository Modules |
| :--- | :--- | :--- | :--- | :--- |
| **1** | **Marimesi Manideep** *(Team Lead)* | [@SASUKE777868](https://github.com/SASUKE777868) | System Architecture, Edge ML (`1M` samples), Firebase & Deployment | `ml/train_civic_models.py`, `civic_ml_engine.dart`, `firestore.rules`, `storage.rules`, Vercel & GitHub CI |
| **2** | **Siddhartha Telagamsetti** | [@siddharthatelagamsetti6-ui](https://github.com/siddharthatelagamsetti6-ui) | Citizen Authentication, Onboarding, Security & Testing | `phone_auth_screen.dart`, `register_screen.dart`, `email_verification_screen.dart`, `security_service.dart`, `test/` |
| **3** | **Maddala Mohan** | [@maddalamohan988-debug](https://github.com/maddalamohan988-debug) | Flutter UI, GPS Precision, 5-Tier Municipal Hierarchy & E-Ticket | `location_service.dart`, `municipal_hierarchy_service.dart`, `municipal_e_ticket_screen.dart`, `facilities_screen.dart` |
| **4** | **Manu Kurapati** | [@manukurapati](https://github.com/manukurapati) | GIS Web Command Centre, Live Tracking & CivicAI Web Assistant | `src/App.tsx`, `src/pages/TrackPage.tsx`, `src/MapPanel.tsx`, `src/components/AiChatPanel.tsx` |

- **Project Guide & Reviewer:** [@suchandika](https://github.com/suchandika)

---

## 2. Repository Commit History (`production` Branch)

| Commit Hash | Branch | Scope | Summary of Changes |
| :--- | :--- | :--- | :--- |
| `5441d72` | `production` | ML & Docs | `docs & ml: add project documentation, patent spec context, and 1M-sample ML pipeline` |
| `c7ba5fe` | `production` | Mobile App | `feat(app): add CivicConnect Flutter mobile app (Android 7-16+, CivicML v6.0.0, 5-tier hierarchy, e-ticket)` |
| `a248495` | `production` | Web Portal | `feat(web): add GIS Command Centre, live tracking, and compact CivicAI assistant panel` |
| `a086e11` | `production` | Setup Docs | `docs: add app installation and account setup instructions at top of README` |
| `6edb640` | `production` | Team Docs | `docs: add 4-student team-wise commits and contribution document` |
| `a14d50b` | `production` | Team Links | `docs: add verified GitHub profiles for all 4 students and project guide` |
| `8dd0b33` | `production` | Auth & Profile | `Fix profile sync, language settings, mandatory email verification, 1m rate limit, and saved login details` |
| `5acfc93` | `production` | License | `chore: add MIT License` |

---

## 3. Detailed Individual Contributions

### Student 1: Marimesi Manideep (`@SASUKE777868`) — Team Lead, Edge AI & Cloud Infrastructure
- Designed the end-to-end CivicConnect architecture connecting the Flutter Android client, Cloud Firestore, Firebase Storage, and React GIS Command Centre.
- Built the sparse TF-IDF + domain feature ML pipeline ([ml/train_civic_models.py](ml/train_civic_models.py)) trained on **1,000,000** civic grievance samples across 7 categories (`XGBoost` 100.00%, `Logistic Regression` 100.00%, `Random Forest` 99.72%, `Multinomial NB` 99.94%) and exported `CivicML v6.0.0` ([civic_ml_model.json](ml/civic_ml_model.json)).
- Configured Firebase (`civiccoonect`), least-privilege [firestore.rules](civicconnect_app/firestore.rules) & [storage.rules](civicconnect_app/storage.rules), Android 7–16+ (`minSdk 24`, `targetSdk 36`) release signing, Vercel production deployment, and GitHub repository setup.

### Student 2: Siddhartha Telagamsetti (`@siddharthatelagamsetti6-ui`) — Authentication, Onboarding, Security & QA
- Implemented citizen authentication flows: Phone OTP (`+91`) with rate limiting ([phone_auth_screen.dart](civicconnect_app/lib/screens/auth/phone_auth_screen.dart)), Email/Password registration with 5-rule password validation ([register_screen.dart](civicconnect_app/lib/screens/auth/register_screen.dart)), and Email Confirmation verification ([email_verification_screen.dart](civicconnect_app/lib/screens/auth/email_verification_screen.dart)).
- Built Citizen Onboarding ([citizen_onboarding_screen.dart](civicconnect_app/lib/screens/auth/citizen_onboarding_screen.dart)) with required email & multi-language selection, plus resilient sign-out cleanup in [profile_screen.dart](civicconnect_app/lib/screens/profile/profile_screen.dart).
- Contributed to defense-in-depth security ([security_service.dart](civicconnect_app/lib/services/security_service.dart)), Android 12+ [data_extraction_rules.xml](civicconnect_app/android/app/src/main/res/xml/data_extraction_rules.xml), and Flutter automated widget/unit tests (`152/152` passing).

### Student 3: Maddala Mohan (`@maddalamohan988-debug`) — Precision Geolocation, 5-Tier Hierarchy & E-Ticket
- Implemented parallel high-precision GNSS acquisition (`5.0 s` race with `<= 10.0 m` early lock) and reverse-geocoding area accuracy in [location_service.dart](civicconnect_app/lib/services/location_service.dart).
- Built the 5-tier Indian Municipal Hierarchy resolver ([municipal_hierarchy_service.dart](civicconnect_app/lib/services/municipal_hierarchy_service.dart)) with locality-aware Zone/Circle matching and `18 km` metro boundary protection.
- Implemented idempotent complaint submission ([firestore_submission_service.dart](civicconnect_app/lib/services/firestore_submission_service.dart)), Municipal Facilities discovery ([facilities_screen.dart](civicconnect_app/lib/screens/facilities/facilities_screen.dart)), and the Municipal E-Ticket ([municipal_e_ticket_screen.dart](civicconnect_app/lib/screens/report/municipal_e_ticket_screen.dart)) with live `?track=` verification links.

### Student 4: Manu Kurapati (`@manukurapati`) — GIS Web Command Centre, Tracking & CivicAI Web UI
- Built the React + TypeScript + Vite GIS Command Centre ([src/App.tsx](civicconnect-gis-command-centre/civicconnect-gis-command-centre/src/App.tsx)) with real-time Firestore `onSnapshot` listeners and role-gated Citizen, Officer, and Admin portals.
- Implemented interactive Leaflet GIS hotspot mapping ([src/MapPanel.tsx](civicconnect-gis-command-centre/civicconnect-gis-command-centre/src/MapPanel.tsx)), public & authenticated ticket tracking ([src/pages/TrackPage.tsx](civicconnect-gis-command-centre/civicconnect-gis-command-centre/src/pages/TrackPage.tsx)), and formula-safe CSV exports ([src/pages/AdminCsvPage.tsx](civicconnect-gis-command-centre/civicconnect-gis-command-centre/src/pages/AdminCsvPage.tsx)).
- Developed the Compact CivicAI Assistant Panel with quick prompts ([src/components/AiChatPanel.tsx](civicconnect-gis-command-centre/civicconnect-gis-command-centre/src/components/AiChatPanel.tsx)) and verified web lint/unit tests (`eslint` 0 errors, `vitest` 11/11 passing).

---

## 4. Phase-Wise Contribution Breakdown

| Project Phase | Deliverable | Lead Contributors |
| :--- | :--- | :--- |
| **Phase 1–2** | Field Survey, Architecture & UI Wireframes | All 4 Team Members |
| **Phase 3** | Firebase Auth (Phone OTP + Email Rules + Verification) | Siddhartha Telagamsetti, Marimesi Manideep |
| **Phase 4–5** | GPS Precision, 5-Tier Hierarchy, Idempotent Submission & E-Ticket | Maddala Mohan, Marimesi Manideep |
| **Phase 6–7** | GIS Web Command Centre, Live Tracking, CivicAI Panel & `1M` ML Engine | Manu Kurapati, Marimesi Manideep |
| **Verification & Review** | `152` Flutter Tests, `11` Web Tests, APK Compliance & Guide Review | All 4 Team Members · Guide: [@suchandika](https://github.com/suchandika) |
