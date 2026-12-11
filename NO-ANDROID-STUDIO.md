# Android Studio ছাড়াই Flutter App Run করা (শুধু VS Code + আসল Phone)

Android Studio লাগবেই — এমন কোনো কথা নেই। App build করতে যেটা সত্যিই
লাগে সেটা হলো **Android SDK**, আর সেটা Android Studio ছাড়া ছোট
**Command-line Tools** দিয়েই install করা যায় (Studio-র ~1 GB-এর বদলে
~130 MB)। Emulator-এর বদলে তোমার **আসল phone**-টাই device হিসেবে
ব্যবহার হবে — বরং emulator-এর চেয়ে দ্রুত চলে।

---

## Step 1 — JDK 17 install করো (একবারই)

`sdkmanager` আর Gradle চালাতে Java লাগে — Android Studio থাকলে ওটা
সাথে আসে, না থাকলে নিজে install করতে হয়:

1. https://adoptium.net থেকে **Temurin 17 (JDK)** Windows installer নামাও
2. Install করার সময় **"Set JAVA_HOME variable"** option টা tick দাও
   (না দিলে পরে System Environment Variables-এ `JAVA_HOME` =
   JDK-র folder নিজে যোগ করতে হবে)

## Step 2 — Android Command-line Tools install করো

1. https://developer.android.com/studio খুলে একদম নিচে স্ক্রল করে
   **"Command line tools only"** অংশ থেকে Windows-এর zip টা নামাও
   (`commandlinetools-win-..._latest.zip`)
2. এই folder টা বানাও: `C:\Android\Sdk\cmdline-tools\latest`
3. Zip টা extract করলে `cmdline-tools` নামে একটা folder পাবে — ওর
   **ভেতরের সব file** উপরের `latest` folder-এ রাখো।
   ঠিকঠাক হলে এই file টা থাকবে:
   `C:\Android\Sdk\cmdline-tools\latest\bin\sdkmanager.bat`

## Step 3 — Environment Variables ঠিক করো

Windows Search-এ **"Edit the system environment variables"** খুলে
→ Environment Variables:

- নতুন variable: `ANDROID_HOME` = `C:\Android\Sdk`
- **Path**-এ এই 3টা যোগ করো:
  - `C:\src\flutter\bin` (Flutter আগে থেকে থাকলে হয়তো আছেই)
  - `%ANDROID_HOME%\platform-tools`
  - `%ANDROID_HOME%\cmdline-tools\latest\bin`

তারপর VS Code / terminal **বন্ধ করে আবার খোলো** (নাহলে নতুন PATH পাবে না)।

## Step 4 — দরকারি Android package গুলো install করো

VS Code-এর Terminal-এ একে একে চালাও:

```
sdkmanager "platform-tools" "platforms;android-35" "build-tools;35.0.0"
```

মাঝে license চাইলে `y` চাপো। তারপর:

```
flutter doctor --android-licenses
```
সবগুলোতে `y` দাও। শেষে:
```
flutter doctor
```
**Android toolchain**-এর পাশে ✓ এলেই SDK setup শেষ।
(flutter doctor যদি অন্য version চায় — যেমন android-34 — তাহলে
ওই version টাই `sdkmanager` দিয়ে install করে নাও।)

## Step 5 — Phone connect করে Run করো

বাকি সব `RUN-IN-VSCODE.md`-এর মতোই (project বানানো, file replace,
google-services.json) — শুধু device হিসেবে emulator-এর বদলে phone:

1. Phone-এ **Developer options** চালু করো: Settings → About phone →
   **Build number**-এ 7 বার tap
2. Developer options-এ **USB debugging** ON
3. USB cable দিয়ে PC-তে লাগাও → phone-এ **Allow USB debugging** → OK
   (Vivo phone-এ "Install via USB" option থাকলে সেটাও ON রাখো)
4. VS Code-এ `hallbite_app` folder খুলে Terminal-এ check করো:
   ```
   flutter devices
   ```
   তোমার phone-এর নাম দেখা গেলেই ঠিক আছে।
5. `lib/main.dart` খুলে **F5** (অথবা `flutter run`) — app সরাসরি
   তোমার phone-এ install হয়ে খুলে যাবে।

## Emulator চাইলে (optional, Studio ছাড়াও হয়)

```
sdkmanager "emulator" "system-images;android-35;google_apis;x86_64"
avdmanager create avd -n hallbite_pixel -k "system-images;android-35;google_apis;x86_64" -d pixel_7
flutter emulators --launch hallbite_pixel
```
তবে আসল phone থাকলে emulator-এর দরকার নেই — phone-এই দ্রুত চলে।

## সমস্যা হলে

- **`sdkmanager` চেনে না** → Step 3-এর Path ঠিকমতো হয়েছে কিনা আর
  terminal নতুন করে খুলেছো কিনা দেখো
- **"JAVA_HOME is not set"** → Step 1 আবার দেখো; JDK install-এর পর
  terminal/VS Code restart দাও
- **`flutter devices`-এ phone নেই** → cable বদলাও, phone-এ USB mode
  "File Transfer" দাও, USB debugging prompt টা আবার আসে কিনা দেখো
- যেকোনো error-এর লাল লেখা copy করে পাঠালে কোন step-এ আটকেছো
  বুঝে বলে দেবো
