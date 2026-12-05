# Class Manager — Android Admin App

Lightweight Material 3 Flutter Android companion app for the part-time class teacher/admin. Connect it directly to your deployed Nuxt Cloudflare Worker (`https://dashboard.sanghakh122333.workers.dev`).

## Features

1. **Approvals (Default Tab):**
   - View pending Telegram sign-ups in real time.
   - Tap **Fill Info & Approve** to enter the student's **Full Name** and **Contact**, create the student record, link the Telegram account, and approve access in one step (or link to an existing student / approve as admin / reject).
2. **Students:**
   - Search students by name, contact, or `@username`.
   - Filter by `All`, `Active`, or `Inactive`.
   - View contact info, Telegram link status, and full monthly payment history; edit or add students.
3. **Unpaid Alerts:**
   - Switch months (`< YYYY-MM >`), view total remaining balance to collect, and settle balances with 1-tap **Pay Full** or **Partial Pay** (`+ Add`, quick chips, note).

---

## How Teacher Login Works (Zero WebView / Zero Setup)

1. The teacher sends `/app` to your Telegram class bot (or an admin clicks **Android App Code** on Web Admin `/admin/approvals`).
2. The bot / web page shows an 8-character code (`XXXX-XXXX`, valid 5–10 minutes).
3. The teacher pastes the code into the Android app once and taps **Sign In**. The signed session token stays saved on the phone.

---

## Build the Android APK

Run on any machine with Flutter + Android Gradle internet access:

```bash
flutter pub get
flutter test
flutter build apk --release
```

The APK will be output at:
`build/app/outputs/flutter-apk/app-release.apk`

Send that APK directly to your teacher's Android phone in Telegram to install for free (\$0 Play Store fee).

---

## Zero-Reinstall Updates (Optional — Shorebird OTA)

If you want future UI or bug fixes to update automatically on the teacher's phone without sending a new `.apk`:

1. Install Shorebird CLI: `curl --proto '=https' --tlsv1.2 https://raw.githubusercontent.com/shorebirdtech/install/main/install.sh -sSf | bash`
2. Initialize inside this folder: `shorebird init`
3. Build your initial release APK: `shorebird release android --artifact apk`
4. Push instant over-the-air updates anytime: `shorebird patch android`
