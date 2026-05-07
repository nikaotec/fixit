# Tech Stack

## Frontend

| Technology | Version | Purpose |
|------------|---------|---------|
| Flutter | 3.x | UI Framework |
| Dart | 3.x | Language |
| Provider | ^6.x | State Management |
| GoRouter | ^14.x | Navigation |

## Firebase Services

| Service | Purpose |
|---------|---------|
| Firebase Auth | Authentication |
| Firestore | Real-time database |
| Firebase Storage | File storage |
| Firebase Messaging | Push notifications |
| Firebase Analytics | Usage analytics |

## Key Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  provider: ^6.0.0
  go_router: ^14.0.0
  cloud_firestore: ^4.0.0
  firebase_auth: ^4.0.0
  firebase_storage: ^11.0.0
  firebase_messaging: ^14.0.0
  firebase_analytics: ^10.0.0
  firebase_core: ^2.0.0
  flutter_localizations: SDK
  flutter_map_tile_caching: ^9.0.0
  pdf: ^3.10.0
  flutter_dotenv: ^5.0.0
```

## Build Configuration

- **Android:** Gradle with `google-services.json`
- **iOS:** Xcode with `GoogleService-Info.plist`

## Environment

- **Min SDK:** Android 21 / iOS 12
- **Offline:** Firestore persistence enabled (unlimited cache)

---
*Stack documented: 2025-05-06*