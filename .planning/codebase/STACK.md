---
title: STACK
date: 2026-05-06
---

# Technology Stack

## Overview

FixIt is a **Flutter + Firebase** mobile application for field service management (technician app). The project has two main components:

- **Frontend**: Flutter/Dart mobile app (iOS & Android)
- **Backend**: Firebase Cloud Functions (Node.js/TypeScript)

---

## Frontend Stack

### Runtime & Language

| Component | Version |
|-----------|---------|
| Flutter SDK | ^3.9.2 |
| Dart | ^3.9.2 |
| Min Android SDK | 21 |
| Min iOS | 12.0 |

### Key Dependencies

**State Management & Routing:**
- `provider: ^6.1.1` — State management via ChangeNotifier
- `go_router: ^17.1.0` — Declarative routing with redirect support

**Firebase SDK:**
- `firebase_core: ^3.8.1`
- `firebase_auth: ^5.3.3` — Authentication (Google Sign-In)
- `cloud_firestore: ^5.6.0` — NoSQL database with offline persistence
- `firebase_storage: ^12.4.0` — File storage
- `firebase_messaging: ^15.1.0` — Push notifications
- `firebase_analytics: ^11.6.0` — Analytics

**UI & Theming:**
- `google_fonts: ^8.0.2` — Typography
- `shimmer: ^3.0.0` — Loading placeholders

**Maps & Location:**
- `flutter_map: ^8.2.2` — OpenStreetMap-based maps
- `flutter_map_tile_caching: ^10.1.1` — Offline tile caching (ObjectBox backend)
- `latlong2: ^0.9.1` — Coordinates
- `geolocator: ^14.0.2` — GPS location

**Media & Documents:**
- `mobile_scanner: ^7.2.0` — QR/barcode scanning
- `signature: ^6.3.0` — Digital signatures
- `image_picker: ^1.1.2` — Camera/gallery access
- `flutter_image_compress: ^2.3.0` — Image compression
- `pdf: ^3.11.3` — PDF generation
- `printing: ^5.14.2` — PDF printing/sharing
- `google_mlkit_text_recognition: ^0.15.1` — OCR

**Speech & Input:**
- `speech_to_text: ^7.3.0` — Voice-to-text
- `intl_phone_number_input: ^0.7.5` — Phone number formatting
- `country_picker: ^2.0.27` — Country selection

**Utilities:**
- `uuid: ^4.3.3` — UUID generation
- `shared_preferences: ^2.2.2` — Local key-value storage
- `path_provider: ^2.1.5` — File system paths
- `url_launcher: ^6.3.2` — External URL handling
- `encrypt: ^5.0.3` — Encryption
- `flutter_dotenv: ^6.0.0` — Environment variables
- `http: ^1.2.2` — HTTP client

### Dev Dependencies

- `flutter_test` — Unit testing
- `integration_test` — Integration testing
- `mocktail: ^1.0.4` — Mocking
- `fake_cloud_firestore: ^3.1.0` — Firestore mocking
- `firebase_auth_mocks: ^0.14.1` — Auth mocking
- `flutter_lints: ^6.0.0` — Linting

---

## Backend Stack

### Runtime

| Component | Version |
|-----------|---------|
| Node.js | 20 |
| TypeScript | ^5.1.0 |
| firebase-functions | ^5.0.0 |
| firebase-admin | ^12.0.0 |

### Key Dependencies

- `firebase-functions: ^5.0.0` — Cloud Functions framework
- `firebase-admin: ^12.0.0` — Admin SDK for Firestore/Auth
- `pdfkit: ^0.17.2` — PDF generation in functions
- `firebase-functions-test` — Testing utilities

---

## Configuration Files

- `frontend/pubspec.yaml` — Flutter dependencies
- `functions/package.json` — Node.js dependencies
- `frontend/firebase.json` — Firebase config (frontend)
- `frontend/l10n.yaml` — Localization config
- `frontend/analysis_options.yaml` — Dart analyzer config
- `.env` — Environment variables (frontend)

---

## Build & Run Commands

```bash
# Frontend
cd frontend
flutter pub get
flutter run

# Backend
cd functions
npm run build
npm run deploy
```

---

## Persistence

- **Firestore**: Offline persistence enabled with unlimited cache
- **SharedPreferences**: Local settings storage
- **ObjectBox (FMTC)**: Offline map tile caching