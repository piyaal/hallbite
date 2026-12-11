# HallBite Flutter App — VS Code-এ Run করার সম্পূর্ণ Guide

এই app আর তোমার website **একই HallBite Firebase backend** ব্যবহার করে —
একই students, tokens, halls, payments। Website-এ কেনা token app-এ দেখা যাবে,
app-এ কেনা token website-এও দেখা যাবে।

এই folder-এ যা আছে: `pubspec.yaml` (package list), `lib/` (4টা Dart file —
সব screen আর logic), আর এই guide। Platform folder গুলো (android/ ইত্যাদি)
তুমি নিজে এক command-এ বানাবে (নিচে Step 2) — কারণ ওগুলো তোমার Flutter
version অনুযায়ী তৈরি হওয়াই নিরাপদ।

---

## Step 1 — দরকারি software install করো (একবারই)

1. **Flutter SDK** — https://docs.flutter.dev/get-started/install/windows
   থেকে zip নামিয়ে `C:\src\flutter`-এ extract করো, আর
   `C:\src\flutter\bin` Windows-এর **PATH**-এ যোগ করো (guide-এই দেখানো আছে)।
2. **VS Code** — https://code.visualstudio.com — তারপর VS Code-এর ভেতরে
   Extensions থেকে **Flutter** extension install করো (Dart-ও সাথে আসবে)।
3. **Android SDK** — দুটো পথের যেকোনো একটা:
   - **সহজ পথ:** **Android Studio** — https://developer.android.com/studio —
     install করার সময় Android SDK আসবেই। Emulator ব্যবহার করতে চাইলে
     Android Studio → Device Manager থেকে একটা virtual device বানিয়ে রাখো।
   - **Android Studio ছাড়া (হালকা পথ):** শুধু Command-line Tools + JDK 17
     দিয়ে SDK install করে আসল phone-এ চালানো যায় — ধাপগুলো
     `NO-ANDROID-STUDIO.md` file-এ আছে। নিজের আসল phone-এ চালাতে চাইলে
     emulator কোনো পথেই লাগে না (Step 5 দেখো)।
4. Terminal-এ check করো:
   ```
   flutter doctor
   ```
   Android toolchain আর VS Code-এর পাশে ✓ থাকলেই হবে। `flutter doctor
   --android-licenses` চাইলে চালিয়ে সব `y` দাও।

## Step 2 — খালি Flutter project বানাও (এক command)

যে folder-এ project রাখতে চাও সেখানে terminal খুলে চালাও:

```
flutter create --org com.piyal hallbite_app
```

এতে `hallbite_app` নামে পুরো project তৈরি হবে, Android package name হবে
**com.piyal.hallbite_app** — এই নামটা Step 4-এ লাগবে, হুবহু এটাই ব্যবহার করো।

## Step 3 — আমার file গুলো বসাও

আমার দেওয়া zip থেকে:
1. `pubspec.yaml` → নতুন `hallbite_app` folder-এর `pubspec.yaml`-এর জায়গায় **replace** করো
2. `lib` folder-এর 4টা file (`main.dart`, `services.dart`, `student_home.dart`,
   `admin_home.dart`) → নতুন project-এর `lib` folder-এ **replace** করো
   (`lib/main.dart` যেটা flutter create বানিয়েছিল, সেটা মুছে আমারটা বসবে)

## Step 4 — Firebase-এর সাথে connect করো (google-services.json)

App-টা Android-এ Firebase চেনার জন্য এই file টা লাগে:

1. Browser-এ **Firebase Console → HallBite project** খোলো
   (https://console.firebase.google.com/project/hallbite/overview)
2. Project overview-তে **"Add app" → Android icon** (🤖) চাপো
3. **Android package name**-এর জায়গায় লেখো: `com.piyal.hallbite_app`
   → Register app
4. **google-services.json** download করে file টা রাখো:
   `hallbite_app/android/app/google-services.json` (ঠিক এই জায়গায়!)
5. বাকি console step গুলো (SDK যোগ করা) Skip/Next দিয়ে পার হয়ে যাও —
   ওগুলো আমরা Step 4B-তে নিজে করছি।

### Step 4B — google-services plugin-এর 2 লাইন যোগ করো

VS Code-এ `hallbite_app` folder খুলে এই 2টা file edit করো:

**ক) `android/settings.gradle.kts`** — `plugins { ... }` অংশে এই লাইনটা যোগ করো:
```
id("com.google.gms.google-services") version "4.4.3" apply false
```

**খ) `android/app/build.gradle.kts`** — উপরের `plugins { ... }` অংশে যোগ করো:
```
id("com.google.gms.google-services")
```

(তোমার Flutter version পুরনো হয়ে file গুলো `.kts` না হয়ে `build.gradle`
হলে: root `android/build.gradle`-এর `dependencies`-তে যোগ করো
`classpath 'com.google.gms:google-services:4.4.3'` আর
`android/app/build.gradle`-এর একদম নিচে যোগ করো
`apply plugin: 'com.google.gms.google-services'`।)

## Step 5 — VS Code-এ Run করো

1. VS Code-এ **File → Open Folder → `hallbite_app`** খোলো
2. নিচে terminal খুলে (Terminal → New Terminal) চালাও:
   ```
   flutter pub get
   ```
3. **Device ঠিক করো** (VS Code-এর নিচে ডানদিকে device-এর নামে click করে বাছো):
   - **আসল phone:** phone-এ Settings → About → Build number-এ 7 বার tap করে
     Developer options চালু করো → **USB debugging** ON → USB cable দিয়ে
     PC-তে লাগাও → phone-এ "Allow USB debugging" দাও। VS Code-এ তোমার
     phone-এর নাম দেখাবে।
   - **Emulator:** Android Studio → Device Manager থেকে virtual device ▶ চালাও,
     তারপর VS Code-এ সেটা বাছো।
4. `lib/main.dart` খুলে **F5** চাপো (অথবা terminal-এ `flutter run`)।
   প্রথম build-এ কয়েক মিনিট লাগতে পারে — app phone/emulator-এ খুলে যাবে।

## Step 6 — Test checklist (website-এর মতোই)

1. **Student Register** — নতুন account → সরাসরি Student Panel
2. **Lunch token কেনো** (Online — simulated) → QR সহ Token Detail খুলবে
3. **My Tokens**-এ token টা আছে; Firestore-এও একই token দেখা যাবে —
   website-এর Admin panel-এও এটা দেখা যাবে (একই database!)
4. Logout → **Admin Login** (তোমার আগের admin account) → Dashboard-এ
   আজকের token, Sales by hall, Unpaid list
5. Manual token কিনে Admin-এর **Approvals** থেকে Approve করো
6. Admin-এর **Verify** tab-এ token ID দিয়ে Check → Mark as used → আবার
   Check দিলে **ALREADY USED**
7. Student account-এ **Verify বলে কিছু নেই** — আগের মতোই admin-only

## পরে APK বানাতে চাইলে (সবাইকে install করতে দেওয়ার জন্য)

```
flutter build apk --release
```
APK পাবে এখানে: `build/app/outputs/flutter-apk/app-release.apk` —
এই file টা যেকোনো Android phone-এ পাঠিয়ে install করা যাবে।

## সমস্যা হলে

- `flutter doctor`-এ ✗ দেখালে ওই লাইনটাই সমস্যা — লেখাটা copy করে আমাকে পাঠাও
- Build error এলে terminal-এর **শেষের লাল লেখাগুলো** copy করে পাঠাও
- "package name mismatch" জাতীয় Firebase error এলে: Console-এ Android
  app-এর package name আর `android/app/build.gradle.kts`-এর
  `applicationId` হুবহু এক কিনা মিলিয়ে দেখো
- iPhone-এর জন্য পরে চাইলে: Mac লাগবে, আর Console থেকে iOS app যোগ করে
  `GoogleService-Info.plist` নামাতে হবে — Android দিয়ে আগে শেষ করো
