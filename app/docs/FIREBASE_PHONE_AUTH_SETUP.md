# CivicConnect: Firebase Real-Time SMS OTP Diagnostics & Setup Guide

This document explains why real-time SMS OTP may fail on Android devices and outlines the exact configuration required in Firebase Console.

---

## 1. Executive Summary & Root Causes

When real-time SMS OTP fails in Flutter with Firebase Authentication on Android, the issue stems from one or more of the following:

1. **Missing Release & Debug Keystore Fingerprints in Firebase Console**:
   - Firebase Phone Authentication uses Android **Play Integrity API** (or SafetyNet / reCAPTCHA fallback) to verify that the app making the OTP request is legitimate.
   - For verification to pass, **both SHA-1 and SHA-256 certificate fingerprints** for both Debug and Release keystores must be added to the Android App in Firebase Console.
   - Currently, `google-services.json` only contains the Debug SHA-1 (`3cb93cf7...`). The Release keystore fingerprints (`civicconnect-release.keystore`) and SHA-256 fingerprints are not registered.
2. **Firebase SMS Region Policy (Mandatory for India +91)**:
   - Firebase enforces SMS fraud prevention. In Firebase Console under **Authentication > Settings > SMS Regions**, India (`+91`) must be explicitly allowed.
3. **Firebase Free Spark Plan Quota Limits**:
   - The free Spark plan restricts SMS delivery to a tiny quota (~10 SMS/day total) and often blocks international telecom delivery.
   - For arbitrary real-time citizen phone numbers, upgrading to the **Blaze (Pay-as-you-go) Plan** is required (first 10,000 phone verifications/month are free).
4. **Zero-Cost Instant Testing using Firebase Test Numbers**:
   - Firebase allows registering specific test numbers (e.g., `+91 9876543210` with OTP `123456`) that bypass carrier delivery, quotas, and Play Integrity checks entirely.

---

## 2. Keystore Fingerprints for CivicConnect

### Release Keystore (`android/app/civicconnect-release.keystore`)
Used when building production/release APKs (`civicconnect-latest.apk`, `app-release.apk`):

- **Key Alias**: `civicconnect`
- **SHA-1 Fingerprint**:
  ```
  6B:D9:11:EA:65:F9:6E:CE:F0:C5:D7:22:23:A4:3D:4F:04:49:60:C9
  ```
- **SHA-256 Fingerprint**:
  ```
  51:50:DA:71:CC:CF:BB:97:63:AF:2C:D7:07:A5:3C:8D:83:89:6B:38:D6:4C:A0:CB:7E:81:D0:D5:5B:34:FB:2F
  ```

### Debug Keystore (`~/.android/debug.keystore`)
Used during local development (`flutter run`):

- **Key Alias**: `androiddebugkey`
- **SHA-1 Fingerprint**:
  ```
  3C:B9:3C:F7:D0:2B:27:CB:31:12:B0:F0:DD:86:37:D1:DD:A2:57:AE
  ```
- **SHA-256 Fingerprint**:
  ```
  DF:07:F6:A0:3A:46:00:70:7E:3A:8D:58:63:63:7E:C0:67:34:A6:19:20:46:F1:1E:CC:C6:BC:8B:2A:C3:02:73
  ```

---

## 3. Step-by-Step Fix in Firebase Console

### Step A: Add Fingerprints to Firebase Android App
1. Open [Firebase Console](https://console.firebase.google.com/) and select project **`civiccoonect`**.
2. Go to **Project Settings** (gear icon) > **General** tab.
3. Scroll down to **Your apps** and click **Android app (`com.civicconnect.civicconnect_app`)**.
4. Click **Add fingerprint** and add each of the following:
   - `6B:D9:11:EA:65:F9:6E:CE:F0:C5:D7:22:23:A4:3D:4F:04:49:60:C9` (Release SHA-1)
   - `51:50:DA:71:CC:CF:BB:97:63:AF:2C:D7:07:A5:3C:8D:83:89:6B:38:D6:4C:A0:CB:7E:81:D0:D5:5B:34:FB:2F` (Release SHA-256)
   - `DF:07:F6:A0:3A:46:00:70:7E:3A:8D:58:63:63:7E:C0:67:34:A6:19:20:46:F1:1E:CC:C6:BC:8B:2A:C3:02:73` (Debug SHA-256)
5. Download the updated `google-services.json` and replace `android/app/google-services.json`.

---

### Step B: Enable Phone Auth & SMS Region Policy
1. In Firebase Console, go to **Build > Authentication > Sign-in method**.
2. Click **Phone** provider:
   - Ensure the **Enable** toggle is turned **ON**.
3. Go to **Authentication > Settings > SMS Regions**:
   - Ensure **India (+91)** is checked/allowed in the SMS region allowlist.

---

### Step C: Configure Test Phone Numbers (Immediate Testing)
To test right away without SMS delivery charges or carrier delays:
1. In Firebase Console, go to **Authentication > Sign-in method > Phone**.
2. Expand **Phone numbers for testing**:
   - Add Phone Number: `+91 9876543210`
   - Test OTP Code: `123456`
3. Click **Add** and **Save**.
4. In the CivicConnect app, use the **⚡ Quick-Fill Demo Mobile: 9876543210** button and enter `123456`. You will be authenticated immediately.

---

### Step D: Upgrade to Blaze Plan (For Real Carrier SMS Delivery)
1. Firebase free Spark plan blocks or strictly caps real SMS delivery.
2. Go to Firebase Console bottom left > Click **Upgrade** to **Blaze Plan** (Pay as you go).
3. The first 10,000 phone verifications per month are free.
