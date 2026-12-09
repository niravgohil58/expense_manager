# Privacy Policy

**Last Updated: December 9, 2026**

This Privacy Policy explains how **Expense Budget Tracker** (Android package `com.expenseincome.app`, "the app") collects, uses, shares and deletes information. The app is developed and published by **Hiren Gohil** ("we", "our", "us"), an individual developer based in India.

By using the app you agree to this policy. If you do not agree, please do not use the app.

---

## 1. Summary

- Your expenses, income, accounts, budgets, IOUs (*Udhar*) and receipt photos are **stored only on your phone**. We never upload them to our servers.
- To use the app you sign in with Google or with email and password. Only your **name, email address and profile photo** are kept in the cloud (Firebase).
- The free version shows **ads from Google AdMob**. Buying "Remove Ads" turns them off.
- **Crash reports** are sent to Firebase Crashlytics so we can fix bugs. They do not contain your financial records.
- You can **delete your account** at any time inside the app (see section 7).

---

## 2. Information We Collect

### 2.1 Financial data (stays on your phone)
Account names and balances, expenses, income, categories, budgets, transfers, recurring reminders, IOU (*Udhar*) records, notes and attached receipt photos are saved in a private database inside the app on your device. This data is **not** sent to us or to any third party. It leaves your phone only if you yourself export a backup or CSV file and share it.

### 2.2 Account information (cloud)
On Android and iOS you must sign in before using the app, with **Google Sign-In** or **email and password** (Firebase Authentication). We receive and store:
- your **email address**,
- your **display name**,
- your **profile photo URL** (if your Google account has one),
- the time your profile was last updated.

This is stored in Firebase Authentication and in Google Cloud Firestore (`users/{your user id}`). We use it only to sign you in, show your name and photo in the app, and keep your local records tied to your account on the device.

### 2.3 Crash reports
When the app crashes or hits an error, a report is sent to **Firebase Crashlytics**. It contains technical details of the error, your device model, operating system and app version, and a random installation identifier. It does **not** contain your financial records, name or email address.

### 2.4 Advertising data
In the free version, **Google AdMob** shows banner, interstitial and app-open ads. Google may collect your device's advertising ID (Android Advertising ID or iOS IDFA), IP address and general device information to show and measure ads, according to Google's own policy. We do not receive this data.

### 2.5 Purchases
"Remove Ads" is bought through **Google Play Billing** or the **Apple App Store**. Your payment details are handled only by Google or Apple; we never see your card or bank details. The app only checks whether you own the purchase.

### 2.6 Data we do not collect
We do not collect your location, contacts, call logs, SMS messages or files outside the app. We do not sell your data.

---

## 3. How We Use Information

- To sign you in and keep your account secure.
- To provide the app's features on your device.
- To find and fix crashes and errors.
- To show ads in the free version and to unlock "Remove Ads" when you buy it.
- To reply when you contact us.

---

## 4. Permissions

- **Notifications** (`POST_NOTIFICATIONS`): daily reminders, budget warnings and recurring-transaction reminders that you turn on. Related permissions (`RECEIVE_BOOT_COMPLETED`, `WAKE_LOCK`, `VIBRATE`) keep scheduled reminders working after your phone restarts and let them vibrate.
- **Microphone and speech recognition** (`RECORD_AUDIO`; iOS speech recognition): used only while you use the Voice Assistant to add an entry by speaking. Your voice is turned into text by your phone's speech recognition service (on most Android phones, Google's), which may process the audio on its own servers under its own privacy policy. We do not record, store or receive the audio; the app only gets the recognized text.
- **Photos** (Android photo picker; iOS Photo Library): used only when you choose a receipt photo to attach to an expense. The photo is copied into the app's private storage on your phone.

You can turn any permission off in your phone's settings. The related feature will then stop working, but the rest of the app keeps working.

---

## 5. Third-Party Services

The app uses these services, which process data under their own privacy policies:

- **Firebase Authentication** and **Cloud Firestore** (Google): sign-in and your profile. https://firebase.google.com/support/privacy
- **Firebase Crashlytics** (Google): crash reports.
- **Firebase Remote Config** (Google): downloads app settings, such as which ads are shown. It does not receive your personal or financial data.
- **Google AdMob** (Google): ads in the free version. https://policies.google.com/technologies/ads
- **Google Play Billing** / **Apple App Store**: the "Remove Ads" purchase.
- **Google Sign-In** (Google): signing in with your Google account. https://policies.google.com/privacy

Ad consent: where the law requires it (such as the EEA, UK and Switzerland), you are asked for consent before personalised ads are shown through Google's consent form.

---

## 6. Data Retention

- **Financial data** stays on your phone until you delete it, sign in with a different account on the same phone (the app asks first and offers to save a backup), or uninstall the app.
- **Profile data** (name, email, photo) is kept while your account exists and is deleted when you delete your account.
- **Crash reports** are kept by Firebase Crashlytics for up to 90 days.

---

## 7. Account Deletion

You can delete your account and its cloud data at any time.

### 7.1 Delete inside the app
1. Open the app and sign in.
2. Go to **Profile**.
3. Tap **Delete Account**, then **Delete Permanently**.

If Firebase asks you to sign in again for security, sign out, sign in again and repeat the steps.

### 7.2 Delete by email (if you cannot open the app)
Send an email to **higohil58@gmail.com** from the email address you use in the app, with the subject **"Delete my Expense Budget Tracker account"**. We will delete your account within **30 days** and reply to confirm.

### 7.3 What is deleted
- Your Firebase Authentication account (sign-in identity).
- Your profile in Cloud Firestore (name, email address, photo URL).

### 7.4 What is not deleted
- **Records on your phone** (expenses, income, accounts, receipt photos) are not in the cloud, so we cannot see or delete them. They stay on your phone until you erase them: uninstall the app, or clear the app's storage in your phone's settings. Export a backup first if you want to keep them.
- **Crash reports** are not linked to your account and expire automatically within 90 days.
- **Purchase records** are kept by Google Play or the App Store under their own policies.

More details: {{DELETE_URL}}

---

## 8. Security

- Sign-in and profile data are sent over encrypted connections (HTTPS/TLS) and stored by Google Firebase.
- You can turn on an **App Lock PIN**. It is stored only as a hash in your phone's secure storage, and repeated wrong attempts lock the app for a while.
- Your financial records are stored in the app's private storage, which other apps cannot read. Anyone who can unlock your phone and open the app can see them, so we recommend turning on App Lock.

---

## 9. Children

The app is not meant for children under 13, and we do not knowingly collect information from them. If you think a child has given us information, contact us and we will delete it.

---

## 10. Your Rights

Depending on where you live, you may have the right to access, correct or delete your personal information, or to object to its use. You can edit or delete your data inside the app, or contact us using the details below.

---

## 11. Changes to This Policy

We may update this policy. The new version will be posted at this address with a new "Last Updated" date. For important changes we will also tell you inside the app.

---

## 12. Contact Us

**Hiren Gohil** (developer of Expense Budget Tracker)

- Email: **higohil58@gmail.com**
- Phone: **+91 90993 29024**
