# CivicConnect GIS Command Centre

A React + TypeScript website starter based on the three-screen dashboard reference supplied for CivicConnect:

1. **Overview** – KPI cards, service efficiency gauge, complaint trend chart, recent complaints and category breakdown.
2. **GIS Performance** – interactive OpenStreetMap view, issue markers, ward distribution, category chart and department performance.
3. **Field Reporting** – colored operational KPI cards, map view and a working local demo report form.

Additional screens include a searchable complaint register, departments and officer directory. Light/dark mode, responsive navigation, complaint detail drawer and demo status updates are included.

## Run locally

Requirements: Node.js 20 or later and npm.

```bash
npm install
npm run dev
```

Open the local URL printed by Vite (normally http://localhost:5173).

## Firebase integration

The app is prepared for the web client of the **existing CivicConnect Firebase project**. Copy `.env.example` to `.env.local` and set the Firebase web-app configuration values from Firebase Console. Do not put service-account keys in frontend environment variables.

Current screens intentionally show sample records and do not read/write production Firestore data. Before enabling live data:

- Inspect the existing Flutter source, Firestore complaint schema and security rules.
- Confirm the correct Firebase project and web app registration.
- Add role-aware Firestore queries and security rules.
- Keep privileged assignment, role changes, approvals and workflow transitions in trusted Cloud Functions.
- Map the website's normalized states to the mobile app's existing complaint status values without breaking Flutter compatibility.

## Notes

- The GIS map uses OpenStreetMap tiles and requires an internet connection.
- The plotted issue points are illustrative coordinates in the Vijayawada area, not real complaints or a claim about a live municipality.
- The report form and complaint status drawer modify only browser-local demo state.
- Replace sample records with authorized Firestore data only after the integration and security work is complete.
