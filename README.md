# HallBite

HallBite is the Flutter Android app for the Hall Food Token Management
System. It uses the same Firebase backend as the website, so students,
tokens, payments, notices and messages stay in sync between app and web.

## Stack

- **Flutter / Dart**
- **Firebase Authentication**
- **Cloud Firestore**
- `qr_flutter` for token QR codes
- `mobile_scanner` for admin camera QR verification
- `url_launcher` for About Us / Contact Us actions

## Features

- Student registration and login
- Buy Lunch and Dinner tokens (one token per meal per date)
- My Tokens with QR code and unique token ID
- Admin dashboard, approvals, students, prices and reports
- Admin-only token verification, including camera QR scanning
- Notice Board shared with the website
- Student-to-admin messaging with a shared admin inbox
- About Us and Contact Us

Online payment is currently **simulated**. Manual payments must be approved
by an admin before a token becomes redeemable.

## Project layout

```text
lib/main.dart          Landing, authentication and role routing
lib/services.dart      Firebase data layer and business rules
lib/student_home.dart  Student panel
lib/admin_home.dart    Admin dashboard and tools
lib/about_page.dart    About Us / Contact Us
firestore.rules        Shared Firestore security rules
```

## Run the app

This repository contains the app source (`lib/`, `pubspec.yaml`, assets and
guides). To run it with a version-correct Flutter platform scaffold:

1. Create a base project, for example:
   `flutter create --org com.piyal hallbite_app`
2. Replace its `pubspec.yaml` and `lib/` with the files from this repository.
3. Add an Android app to the HallBite Firebase project using package name
   `com.piyal.hallbite_app`.
4. Download `google-services.json` from Firebase Console and place it in
   `android/app/` in your local project. Do not commit private credentials.
5. Add the Google Services Gradle plugin lines described in
   `RUN-IN-ANDROID-STUDIO.md`.
6. Add `assets/piyal.jpg` if it is not present in your checkout.
7. Run `flutter pub get`, then run the app from Android Studio or VS Code.

See `RUN-IN-ANDROID-STUDIO.md` or `RUN-IN-VSCODE.md` for the full
step-by-step setup.

## Screenshots

See the [screenshots gallery](screenshots/README.md).

## Related project

The companion website is **Hall Food Token Management System**, built with
plain HTML, CSS and JavaScript on the same Firebase backend.
