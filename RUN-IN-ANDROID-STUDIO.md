# HallBite Flutter App — Android Studio থেকে Run করার Guide

VS Code-এর guide (`RUN-IN-VSCODE.md`) থেকে পার্থক্য শুধু editor-এ — project,
Firebase connect (google-services.json) আর file গুলো হুবহু একই।

---

## Step 1 — Android Studio + Flutter plugin setup (একবারই)

1. **Android Studio** install করো: https://developer.android.com/studio
   (install-এর সময় Android SDK, Emulator সব আসবে।)
2. **Flutter SDK** install করা না থাকলে আগে করো:
   https://docs.flutter.dev/get-started/install/windows — zip extract করে
   `C:\src\flutter`-এ রাখো।
3. Android Studio খুলে **File → Settings → Plugins → Marketplace**-এ গিয়ে
   **Flutter** লিখে search → **Install** → Studio **restart** দাও।
   (Flutter plugin-এর সাথে **Dart** plugin নিজে থেকেই আসে।)
4. **File → Settings → Languages & Frameworks → Flutter**-এ
   **Flutter SDK path** দাও: `C:\src\flutter` → Apply।
5. নিচের **Terminal** ট্যাবে চালিয়ে check করো:
   ```
   flutter doctor
   ```
   Android Studio আর Android toolchain-এর পাশে ✓ থাকলেই হবে।

## Step 2 — Project খোলো / বানাও

**আগে VS Code-এর steps-এ project বানিয়ে থাকলে:** Android Studio-তে
**File → Open** → `hallbite_app` folder টা বাছো → এটাই যথেষ্ট, Step 3-এ যাও।

**নতুন করে Android Studio থেকেই বানাতে চাইলে:**
1. **File → New → New Flutter Project**
2. বামে **Flutter** বাছো → SDK path ঠিক আছে দেখে **Next**
3. Project name: `hallbite_app` · Location: যেখানে রাখতে চাও ·
   **Organization: `com.piyal`** → **Create**
   (এতে Android package name হবে `com.piyal.hallbite_app` — Step 4-এ
   Firebase-এ হুবহু এই নামটাই লাগবে।)

## Step 3 — আমার file গুলো বসাও (আগের মতোই)

আমার zip থেকে:
1. `pubspec.yaml` → project-এর `pubspec.yaml`-এর জায়গায় **replace**
2. `lib/`-এর 4টা file → project-এর `lib/` folder-এ **replace**
3. Android Studio উপরে একটা বার দেখাবে **"Pub get"** — click করো।
   না দেখালে নিচের Terminal-এ চালাও: `flutter pub get`

## Step 4 — Firebase connect (আগের মতোই)

1. Firebase Console → **HallBite** → **Add app → Android 🤖**
2. Package name: `com.piyal.hallbite_app` → Register app
3. **google-services.json** download করে রাখো:
   `hallbite_app/android/app/google-services.json`
   (Android Studio-র বাম প্যানেলে উপরে **Android** view থেকে **Project**
   view-তে switch করলে আসল folder গুলো দেখা যায় — file টা Explorer/
   Finder দিয়েও ওই folder-এ ফেলা যায়।)
4. Plugin-এর 2 লাইন যোগ করো:
   - `android/settings.gradle.kts`-এর `plugins { }`-এ:
     `id("com.google.gms.google-services") version "4.4.3" apply false`
   - `android/app/build.gradle.kts`-এর `plugins { }`-এ:
     `id("com.google.gms.google-services")`
   (বাম প্যানেলে এই file গুলো **Gradle Scripts** অংশেও পাওয়া যায়।)

## Step 5 — Device ঠিক করো

**Emulator (virtual phone):**
1. ডান পাশের **Device Manager** icon (বা Tools → Device Manager) খোলো
2. **+ → Create Virtual Device** → একটা Pixel phone বাছো → **Next**
3. একটা system image (যেমন API 35) **Download** করে **Finish**
4. Device Manager-এ ▶ চাপলেই emulator চালু হবে

**আসল phone:**
1. Phone-এ **Developer options** চালু করো (Settings → About phone →
   Build number-এ 7 বার tap) → **USB debugging** ON
2. USB cable দিয়ে PC-তে লাগাও → phone-এ **Allow USB debugging** দাও

যেটাই করো, Android Studio-র **উপরের toolbar-এ device dropdown**-এ
তোমার phone/emulator-এর নাম দেখা যাবে।

## Step 6 — Run করো ▶

1. বাম প্যানেল থেকে **`lib/main.dart`** খোলো
2. উপরের toolbar-এ **device dropdown** থেকে device টা বাছো
3. সবুজ **▶ Run** button চাপো (shortcut: **Shift + F10**)
4. নিচে **Run console**-এ build-এর অগ্রগতি দেখা যাবে — প্রথমবার
   কয়েক মিনিট লাগতে পারে। শেষ হলে app টা phone/emulator-এ খুলে যাবে।

**Code বদলে আবার পুরো run না করে দেখতে চাইলে:**
- ⚡ **Hot Reload** (Ctrl + \\) — ছোট UI বদল সঙ্গে সঙ্গে দেখা যায়
- 🔄 **Hot Restart** — app টা গোড়া থেকে আবার চালু হয়

## Step 7 — Test (আগের checklist-টাই)

1. Student Register → Student Panel → Lunch token (Online) → QR detail
2. Logout → Admin Login (আগের admin account) → Dashboard / Approvals /
   Verify — website-এর একই data দেখা যাবে

## QR scan (camera) — Admin Verify-তে token check

Camera দিয়ে QR scan করার button টা **Verify tab-এর একদম উপরে** থাকে —
Dashboard tab-এ না। চালু করতে:

1. **শুধু এই 2টা file** zip থেকে তোমার চলতি project-এ replace করো:
   - `pubspec.yaml` → `hallbite_app/pubspec.yaml`
   - `lib/admin_home.dart` → `hallbite_app/lib/admin_home.dart`
   - ⚠️ **পুরো zip টা project-এর উপর copy কোরো না** — তাতে
     `android/` folder-এর setup (google-services.json, build.gradle.kts-এর
     minSdk/NDK ঠিক করা) নষ্ট হয়ে যাবে। শুধু উপরের 2টা file-ই বদলাবে।
2. **CAMERA permission** যোগ করো:
   `android/app/src/main/AndroidManifest.xml` খুলে `<application ...>`
   লাইনের ঠিক আগে বসাও:
   ```xml
   <uses-permission android:name="android.permission.CAMERA" />
   ```
3. Terminal-এ (`Alt + F12`) চালাও: `flutter pub get` — শেষে
   **"Got dependencies!"** আসতেই হবে।
4. **■ Stop করে আবার ▶ Run** করো — Hot Reload / Hot Restart-এ নতুন
   plugin ঢুকবে না। Run console-এ **BUILD SUCCESSFUL** হয়ে app টা
   phone-এ নিজে থেকে আবার খোলা পর্যন্ত অপেক্ষা করো।
5. Admin login → নিচের bar-এ সবচেয়ে ডানদিকের **Verify** tab → ওই
   screen-এর একদম উপরে বড় button: **📷 Scan QR with camera**
   (Token ID বাক্সের আগে)। প্রথম scan-এ phone-এ camera permission
   **Allow** দাও। Scan করলেই token-এর **VALID / PENDING / USED**
   result আসবে।

**Button না দেখালে** — file গুলো ভুল folder-এ গেছে, অথবা পুরনো build-ই
phone-এ চলছে। এই 2টা check করো:
- `pubspec.yaml` খুলে **Ctrl + F** → `mobile_scanner` পাওয়া যায় কিনা
- `lib/admin_home.dart` খুলে **Ctrl + F** → `Scan QR with camera`
  পাওয়া যায় কিনা
- ❌ না পেলে file গুলো সম্ভবত zip extract করা folder-এ replace হয়েছে —
  ঠিক জায়গা: `<your hallbite_app project folder>\`
  (ওই folder-এর ভেতরে `pubspec.yaml` আর `lib\admin_home.dart`)।

## APK বানাতে চাইলে

Android Studio-তে **Build → Flutter → Build APK** — অথবা Terminal-এ:
```
flutter build apk --release
```
APK: `build/app/outputs/flutter-apk/app-release.apk`

## সমস্যা হলে

- **"Flutter SDK not found"** → Step 1-এর 4 নম্বর (SDK path) আবার check করো
- **Build error: `minSdkVersion 21 cannot be smaller than version 23`**
  (firebase-auth-এর জন্য) → `android/app/build.gradle.kts` file-এ,
  `defaultConfig { }`-এর ভেতরে `minSdk = flutter.minSdkVersion`
  লাইনটা বদলে করো: `minSdk = 23`, তারপর Ctrl + S → Sync Now → আবার ▶ Run
- **NDK warning: `cloud_firestore / firebase_auth requires Android NDK 27.0.12077973`**
  → এটা শুধু warning, error না — **ignore করলেই চলবে**। NDK 26-এই
  build হয়। `ndkVersion = "26.3.11579264"` থাকলে ওভাবেই রেখে Run দাও।
- **NDK 27-তে `[CXX1101] NDK at ...\ndk\27.0.12077973 did not have a source.properties file`**
  → Gradle-এর auto-download অর্ধেকে থেমে NDK 27 নষ্ট হয়ে গেছে। **Plan B (সহজটা আগে):**
  `ndkVersion` আবার `"26.3.11579264"` করে Run দাও, warning-টা ignore করো।
  তাতেও না হলে **Plan A:** Android Studio বন্ধ করে
  `C:\Users\<your-username>\AppData\Local\Android\Sdk\ndk\27.0.12077973` folder টা
  delete করো, তারপর Tools → SDK Manager → SDK Tools → Show Package Details
  → NDK (Side by side) → 27.0.12077973 tick দিয়ে Apply (100% শেষ না হওয়া
  পর্যন্ত বন্ধ কোরো না), folder-এ `source.properties` আছে কিনা check করো,
  C: drive-এ অন্তত 5 GB ফাঁকা রেখো, তারপর `ndkVersion = "27.0.12077973"` করে Run দাও।
- **Note: `Some input files use or override a deprecated API`**
  → এটাও error না, Java compiler-এর সাধারণ note — build compilation
  stage-এ পৌঁছে গেছে বোঝায়। Console-এর একদম শেষে `BUILD SUCCESSFUL` খুঁজো।
- **Gradle/build error** → Terminal-এ `flutter clean` তারপর `flutter pub get`
  দিয়ে আবার Run; তাতেও না হলে error-এর শেষের লাল অংশটা copy করে আমাকে পাঠাও
- **Emulator খুব slow / চালু হয় না** → PC-র BIOS-এ Virtualization (VT-x)
  ON লাগতে পারে; সহজ বিকল্প — আসল phone দিয়ে চালাও
- **Firebase package mismatch error** → Console-এ দেওয়া package name আর
  `android/app/build.gradle.kts`-এর `applicationId` হুবহু এক কিনা দেখো

## Notice Board — Admin notice পাঠাবে, সবাই দেখবে

Admin একটা notice পাঠালে সেটা **সব user-এর home screen-এ Notice Board-এ**
দেখা যাবে। Student-এর panel-এ শুধু board টা থাকে; notice লেখার box টা
শুধু Admin-এর **Notice tab**-এ থাকে। চালু করতে:

1. **শুধু এই 3টা file** zip থেকে তোমার চলতি project-এ replace করো:
   - `lib/services.dart` → `hallbite_app/lib/services.dart`
   - `lib/student_home.dart` → `hallbite_app/lib/student_home.dart`
   - `lib/admin_home.dart` → `hallbite_app/lib/admin_home.dart`
   - ⚠️ পুরো zip টা project-এর উপর copy কোরো না (আগের সতর্কতাই)।
   - Replace-এর পর Android Studio-তে খুলে **Ctrl + F** দিয়ে যাচাই করো:
     `admin_home.dart`-তে `Send a notice`, `student_home.dart`-তে
     `Notice Board` পাওয়া যায় কিনা।
2. **নতুন কোনো plugin নেই** — তাই `flutter pub get` লাগবে না।
   তবু **■ Stop করে আবার ▶ Run** করো, **BUILD SUCCESSFUL** হয়ে app
   phone-এ আবার খোলা পর্যন্ত অপেক্ষা করো।
3. **Firestore Rules publish করো (একবার, জরুরি):** notice একটা নতুন
   collection (`notices`), তাই rules-এ অনুমতি না দিলে পাঠাতে গেলে
   permission-denied আসবে। Browser-এ **Firebase Console → HallBite →
   Firestore Database → Rules** → zip-এর ভেতরের `firestore.rules`
   file-এর **পুরো লেখাটা** copy করে ওখানে বসাও → **Publish**।
   (Rules-এ যা আছে: login করা যে কেউ board পড়তে পারবে, notice
   পাঠানো/মুছতে পারবে শুধু admin।)
4. **Test:** Admin login → নিচের bar-এ **Notice** tab → box-এ একটা
   notice লিখে **Send notice** → Logout → Student login → Student
   Panel-এর উপরে **📢 Notice Board**-এ notice টা দেখা যাবে।
   পুরনো notice মুছতে Admin-এর Notice tab-এ list থেকে 🗑 চাপো।

**Notice পাঠাতে permission-denied এলে** — Step 3-এর rules publish
হয়নি, অথবা পুরনো rules বসানো আছে। `firestore.rules` file টা হুবহু
zip-এরটা কিনা মিলিয়ে আবার Publish করো।

## Messages — Student ↔ Admin chat

প্রতিটা student-এর একটা করে **private conversation** থাকে Admin-দের
সাথে। Student তার panel থেকে message পাঠায়; **যেকোনো admin** Admin
panel-এর **Messages tab**-এ সব conversation দেখতে পায় আর যেকোনো
thread-এ reply দিতে পারে। একজন student অন্য student-এর message
দেখতে পারে না। Website-এর সাথেও একই chat — একই `messages` collection।

1. **শুধু এই 3টা file** zip থেকে তোমার চলতি project-এ replace করো:
   - `lib/services.dart` → `hallbite_app/lib/services.dart`
   - `lib/student_home.dart` → `hallbite_app/lib/student_home.dart`
   - `lib/admin_home.dart` → `hallbite_app/lib/admin_home.dart`
   - ⚠️ পুরো zip টা project-এর উপর copy কোরো না।
   - যাচাই: **Ctrl + F** — `admin_home.dart`-তে `Messages`,
     `student_home.dart`-তে `Message Admin` পাওয়া যায় কিনা।
2. **নতুন কোনো plugin নেই** — `flutter pub get` লাগবে না। তবু
   **■ Stop করে আবার ▶ Run** করো, **BUILD SUCCESSFUL** পর্যন্ত অপেক্ষা করো।
3. **Firestore Rules publish করো (একবার, জরুরি):** `messages` নতুন
   collection — **Firebase Console → HallBite → Firestore Database →
   Rules** → zip-এর `firestore.rules`-এর পুরো লেখা বসিয়ে **Publish**।
   (Notice-এর rules publish করে থাকলেও এই নতুন অংশটার জন্য আবার
   publish করতে হবে।)
4. **Test:** Student login → Student Panel-এর নিচে ডানদিকে ভাসমান
   **💬 Messenger-style button** → চাপলেই পুরো chat screen খুলবে →
   একটা message পাঠাও → Logout → Admin login → নিচের bar-এ
   **Messages** tab → student-এর নামে conversation → খুলে **reply**
   দাও → আবার Student login → reply টা তার thread-এ দেখা যাবে।

**Message পাঠাতে permission-denied এলে** — Step 3-এর rules publish
হয়নি। zip-এর হুবহু `firestore.rules` বসিয়ে আবার Publish করো।

## About Us — Home page-এর নিচে button, 2টা profile + Contact Us

Home (landing) page-এর একদম নিচে **About Us** button আছে। চাপলে
About page খোলে: ২টা profile (Wahidul Hasan Piyal — ছবিসহ,
Tania Sultana Asha — blank ছবি), দুজনের Gmail ও phone, আর নিচে
**Contact Us** — নাম + message লিখে **Send Email** চাপলে phone-এর
email app খুলে যাবে, message তৈরি অবস্থায়।

1. Zip থেকে replace/add করো:
   - `pubspec.yaml` replace (নতুন plugin `url_launcher` + assets যোগ হয়েছে)
   - `lib/main.dart` replace
   - `lib/about_page.dart` **নতুন file** — `lib/` folder-এ add করো
   - `assets/piyal.jpg` **নতুন file** — project-এর root-এ `assets`
     নামে folder বানিয়ে তার ভেতরে রাখো
2. Terminal-এ `flutter pub get` চালাও — শেষে **"Got dependencies!"**
   আসতে হবে (নতুন plugin-এর জন্য এই ধাপটা জরুরি)।
3. **■ Stop করে আবার ▶ Run** — BUILD SUCCESSFUL পর্যন্ত অপেক্ষা করো।
4. **Test:** App খুললে landing page-এর নিচে **About Us** → profile
   দুটো দেখা যাবে → Gmail-এ tap করলে email app খুলবে, phone-এ tap
   করলে dialer আসবে → Contact Us থেকে একটা test email পাঠাও।

## About Us — logged-in অবস্থাতেও দেখা যাবে (patch)

Landing page ছাড়াও এখন Student Panel ও Admin Dashboard-এর উপরের
bar-এ 👥 icon আছে — চাপলেই About page খুলবে। নতুন plugin নেই, তাই
`flutter pub get` লাগবে না।

1. Zip থেকে **শুধু এই 2টা file** replace করো:
   - `lib/student_home.dart` → `hallbite_app/lib/student_home.dart`
   - `lib/admin_home.dart` → `hallbite_app/lib/admin_home.dart`
   - যাচাই: **Ctrl + F** — দুটো file-এই `AboutPage` পাওয়া যায় কিনা।
2. **■ Stop করে আবার ▶ Run** — BUILD SUCCESSFUL পর্যন্ত অপেক্ষা করো।
3. **Test:** Student login → উপরের bar-এ 👥 → About page → Back →
   Student Panel-এ ফিরে আসবে। Logout → Admin login → Admin Dashboard-এর
   উপরের bar-এও 👥 → About page খুলবে।
