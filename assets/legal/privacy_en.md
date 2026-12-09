# Privacy Policy

**Last Updated: December 2026**

Your privacy is paramount to us. This Privacy Policy explains how **Expense Budget Tracker** ("Expense Manager", "we", "our", or "us") collects, uses, protects, and discloses information when you use our mobile application.

---

## 1. Information We Collect

### 1.1 Local Financial Data (Stored Locally on Your Device)
The core information you manage—including account names, account balances, expenses, incomes, categories, budgets, recurring reminders, debt/credit (*Udhar*) records, and attached receipt images—is **stored locally on your device** in a private SQLite database. We do **not** upload or sell your private transaction records to any third party.

### 1.2 Account Information
On Android and iOS you sign in with Google Sign-In or Email/Password (Firebase Authentication) before using the app:
- We collect your **email address**, **display name**, and **profile photo URL**.
- This information is stored securely in Firebase Authentication and Google Cloud Firestore (`users/{uid}`) to manage your identity and cloud account state.
- Your transactions, balances and other financial records are **not** part of this profile and are not uploaded.

### 1.3 Crash Reports & Device Information
- **Crash reports (Firebase Crashlytics)**: When the app crashes or hits an error, a report is sent to Firebase Crashlytics. It contains technical details about the error, your device model, operating system and app version, and a random installation identifier. It does not include your financial records, email address or name.
- When viewing ads or using online features, general device and network information may also be processed by Google Play Services and Firebase.

---

## 2. Device Permissions We Request

The application requests only permissions strictly necessary for its features:

- **Notifications (`POST_NOTIFICATIONS`)**: Used to deliver daily reminder alerts, budget warnings, and recurring transaction reminders configured by you. Related permissions (`RECEIVE_BOOT_COMPLETED`, `WAKE_LOCK`, `VIBRATE`) keep scheduled reminders working after your phone restarts and let them vibrate.
- **Microphone & Speech Recognition (`RECORD_AUDIO`, `SPEECH_RECOGNITION`)**: Used strictly when you open the Voice Assistant to dictate transaction entries via speech-to-text. Your voice is converted to text by your device's speech recognition service (on most Android phones, Google's), which may process the audio on its own servers under its own privacy policy. We do not record, store, or receive the audio; the app only receives the recognized text.
- **Photo Library / Gallery (`READ_MEDIA_IMAGES` / Photo Library access)**: Used only when you choose to attach a photo of a receipt or bill to an expense record.

---

## 3. Third-Party Services & Advertising

We work with reputable third-party services that may collect information used to identify you according to their own privacy policies:

- **Google Mobile Ads (AdMob)**: Displays in-app banner, interstitial, and app-open advertisements. AdMob may collect and use advertising identifiers (such as Google Advertising ID or IDFA) to serve relevant ads. In regions requiring consent (such as the EEA and UK), we provide a Consent Management Platform (CMP) dialog.
- **Firebase Authentication & Firestore**: Manages identity and user profiles.
- **Firebase Crashlytics**: Receives crash and error reports so we can fix problems (see section 1.3).
- **Firebase Remote Config**: Downloads app settings, such as which ads are shown. It does not receive your personal or financial data.
- **Google Play In-App Billing / Apple StoreKit**: Handles secure payment processing for purchasing "Remove Ads". Financial billing details (credit cards) are processed exclusively by Google/Apple and never touch our servers.

---

## 4. Data Retention and Account Deletion

- **Local Data**: You have complete control over your local data. You can export JSON or CSV backups, wipe the data, or uninstall the app to erase all locally stored records.
- **Signing in with a different account**: Local records belong to the account that created them. If you sign in on the same device with a different account, the app asks first and offers to save a backup, then erases the previous account's local records from the device.
- **Cloud Account Deletion**: You can permanently delete your account and profile data at any time directly within the application by navigating to **Profile → Delete Account**. Upon confirmation, your Firebase Authentication identity and associated Firestore records are permanently deleted. Your local financial records stay on the device until you erase them or uninstall the app.

---

## 5. Security

We take reasonable technical precautions to protect your information:
- You can enable an optional in-app **App Lock PIN**, which is hashed and stored in your device's hardware-backed secure storage (`FlutterSecureStorage`).
- All cloud communications (Firebase Auth, Firestore, Remote Config) are encrypted in transit via Transport Layer Security (TLS/HTTPS).

---

## 6. Children's Privacy

The application is not directed toward children under 13 years of age. We do not knowingly collect personal identifiable information from children under 13.

---

## 7. Changes to This Privacy Policy

We may update this Privacy Policy from time to time. Any updates will be published within the application with a revised "Last Updated" date.

---

## 8. Contact Us

If you have questions or concerns about this Privacy Policy or your data, please contact us at:
**privacy@expenseincome.app**
