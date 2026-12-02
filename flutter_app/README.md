# Smart Riyal — Flutter App

Qatar's AI Budget App, mobile client for the Smart Riyal FastAPI backend.

---

## Prerequisites

| Tool | Version |
|---|---|
| Flutter | 3.22+ (Dart 3.3+) |
| Xcode | 15+ (iOS builds) |
| Android Studio / SDK | API 23+ |
| CocoaPods | latest |

---

## Quick start

```bash
# 1. Go into the app folder
cd "flutter_app"

# 2. Install dependencies
flutter pub get

# 3. Run on a connected device / simulator
flutter run
```

---

## Configuration

The **only** file you need to change for a different backend is:

```
lib/core/constants/app_constants.dart
```

Change `kApiBase`:

```dart
// Local dev
const String kApiBase = 'http://192.168.110.115:8000';

// Staging / production
const String kApiBase = 'https://api.smartriyal.qa';
```

---

## Project structure

```
lib/
├── main.dart                          # Entry point, routing
├── core/
│   ├── constants/app_constants.dart   # kApiBase, colours, keys
│   └── theme/app_theme.dart           # Dark + light MaterialTheme
├── services/
│   ├── api_service.dart               # HTTP client (singleton)
│   ├── auth_service.dart              # Login, register, OTP, logout
│   ├── encryption_service.dart        # AES-256-CBC + PBKDF2
│   ├── secure_storage_service.dart    # Keychain / EncryptedSharedPrefs
│   └── sms_service.dart               # Android SMS reading (bank TX)
├── models/
│   ├── user_model.dart
│   └── auth_response_model.dart
├── providers/
│   └── auth_provider.dart             # Global auth state (ChangeNotifier)
└── screens/
    ├── splash/splash_screen.dart
    ├── onboarding/onboarding_screen.dart
    ├── auth/
    │   ├── phone_screen.dart
    │   ├── otp_screen.dart
    │   ├── login_screen.dart
    │   └── register_screen.dart
    └── dashboard/dashboard_screen.dart
```

---

## Backend endpoints used

| Method | Path | Purpose |
|---|---|---|
| POST | `/auth/login` | Email + password sign-in |
| POST | `/auth/register` | New account |
| POST | `/auth/google` | Google OAuth |
| POST | `/auth/apple` | Apple Sign In |
| POST | `/auth/send-otp` | Send SMS OTP |
| POST | `/auth/verify-otp` | Verify SMS OTP |
| GET | `/user/{id}` | Fetch user profile |
| GET | `/report/{id}` | Fetch budget report |

---

## iOS setup

Add to `ios/Runner/Info.plist`:

```xml
<key>NSFaceIDUsageDescription</key>
<string>Smart Riyal uses Face ID to protect your financial data.</string>

<key>NSCameraUsageDescription</key>
<string>Smart Riyal uses the camera to scan receipts.</string>

<key>NSPhotoLibraryUsageDescription</key>
<string>Smart Riyal accesses your photo library to import receipts.</string>
```

For Apple Sign In, enable the **Sign In with Apple** capability in Xcode:
`Signing & Capabilities → + Capability → Sign In with Apple`

For Google Sign In, add your `REVERSED_CLIENT_ID` to `Info.plist` URL schemes
(from `GoogleService-Info.plist`).

---

## Android setup

Permissions already added to `AndroidManifest.xml`:
- `READ_SMS` + `RECEIVE_SMS` — bank transaction detection
- `USE_BIOMETRIC` — fingerprint login
- `CAMERA` — receipt scanning

For local dev the `res/xml/network_security_config.xml` allows HTTP to
`192.168.110.115` only. All other traffic requires HTTPS.

---

## Security notes

1. **Tokens** are stored in iOS Keychain / Android EncryptedSharedPreferences via `flutter_secure_storage` — never in plain SharedPreferences.
2. **Encryption key** is derived from the user's password using PBKDF2-HMAC-SHA256 (100 000 iterations). The key is stored in the secure enclave; the password is discarded immediately after derivation.
3. **No sensitive data is logged.** Look for `// NOTE: never log this` comments.
4. **Certificate pinning** placeholder is in `ApiService` — implement before production.
5. **Jailbreak / root detection** — add `flutter_jailbreak_detection` package and gate sensitive screens behind the check before going live.

---

## Building for release

```bash
# Android
flutter build apk --release
# or
flutter build appbundle --release

# iOS
flutter build ios --release
```
