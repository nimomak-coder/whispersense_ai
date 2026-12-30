# WhisperSense AI — Beginner-Friendly Setup & Release Guide

Welcome! This project is built so you can run, test, and eventually publish **WhisperSense AI** step by step—even with zero programming experience.

## 1. Software You Need
1. **Flutter SDK** (stable): https://docs.flutter.dev/get-started/install
2. **Android Studio** (for Android emulator & Google Play builds)
3. **Node.js 20+** (already installed on this computer!)
4. **VS Code** (optional, easy code editor)

## 2. Run the Secure Backend Locally
Open a terminal in the project folder and run:
```bash
cd backend
node server.js
```
The backend will start at `http://localhost:8080`.
Test it in your browser: `http://localhost:8080/v1/health`

To enable real Gemini responses, copy `.env.example` to `backend/.env` and add your `GEMINI_API_KEY`.

## 3. Run the Backend Automated Tests
```bash
cd backend
npm test
```

## 4. Run the Flutter Mobile App
Once Flutter is installed:
```bash
flutter pub get
flutter run --dart-define=BACKEND_BASE_URL=http://10.0.2.2:8080
```
*(Use `http://10.0.2.2:8080` for the Android Emulator, or your computer's local IP address for a real phone.)*

## 5. Build a Signed Android App Bundle (.aab) for Google Play
1. Create a signing key (keep it safe!):
   ```bash
   keytool -genkey -v -keystore whispersense-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Build the release bundle:
   ```bash
   flutter build appbundle --release --dart-define=BACKEND_BASE_URL=https://YOUR-CLOUD-RUN-URL
   ```
3. Upload `build/app/outputs/bundle/release/app-release.aab` to Google Play Console.

## 6. Store Checklist
- Replace test AdMob IDs in `lib/core/config/app_config.dart` before production.
- Configure `whispersense_premium_monthly` ($4.99/mo) in Google Play Console and App Store Connect.
- Host `docs/PRIVACY_POLICY.md` at a public URL and link it in the store listing.
- Complete the Google Play Data Safety form declaring transient audio/video processing sent to Google AI infrastructure.
