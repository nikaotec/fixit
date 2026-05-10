# Technology Stack

**Analysis Date:** 2026-05-10

## Languages

**Primary:**
- Dart 3.9.2 - Flutter mobile app (frontend)
- TypeScript 5.1.0 - Firebase Cloud Functions (backend)

**Secondary:**
- JavaScript - Firebase Cloud Functions (legacy/compatibility)
- HTML/CSS - Web assets and Flutter web support

## Runtime

**Flutter:**
- Dart SDK: ^3.9.2
- Platform: iOS, Android, Web (cross-platform mobile)

**Firebase Functions:**
- Node.js 20
- Package Manager: npm

## Frameworks

**Core Mobile:**
- Flutter 8.x - Cross-platform UI framework

**State Management:**
- Provider ^6.1.1 - Dependency injection and state management
- get_it ^8.0.3 - Service locator for dependency injection

**Navigation:**
- go_router ^17.1.0 - Declarative routing

**Backend:**
- Firebase Functions ^5.0.0 - Serverless cloud functions
- firebase-admin ^12.0.0 - Firebase Admin SDK

**Testing:**
- flutter_test - Flutter testing framework
- integration_test - Integration testing SDK
- mocktail ^1.0.4 - Mocking library
- fake_cloud_firestore ^3.1.0 - Firestore testing
- firebase_auth_mocks ^0.14.1 - Auth mocking

**Build/Dev:**
- firebase-functions-test ^3.1.0 - Functions testing
- flutter_lints ^6.0.0 - Linting rules

## Key Dependencies

**Firebase (Backend-as-a-Service):**
- firebase_core ^3.8.1 - Firebase initialization
- firebase_auth ^5.3.3 - Authentication (email/password + Google)
- firebase_messaging ^15.1.0 - Push notifications
- cloud_firestore ^5.6.0 - NoSQL database
- firebase_storage ^12.4.0 - File storage
- firebase_analytics ^11.6.0 - Analytics

**Maps & Location:**
- flutter_map ^8.2.2 - OpenStreetMap integration
- latlong2 ^0.9.1 - Geographic coordinates
- geolocator ^14.0.2 - Device location
- flutter_map_tile_caching ^10.1.1 - Offline tile caching

**Document Processing:**
- pdf ^3.11.3 - PDF generation
- printing ^5.14.2 - PDF printing
- signature ^6.3.0 - Digital signature capture
- flutter_image_compress ^2.3.0 - Image compression

**AI/ML:**
- google_mlkit_text_recognition ^0.15.1 - OCR for text scanning
- speech_to_text ^7.3.0 - Voice-to-text
- Ollama (external) - Local LLM for AI summaries

**QR/Barcode:**
- mobile_scanner ^7.2.0 - Camera-based QR/barcode scanning
- qr_flutter ^4.1.0 - QR code generation

**UI Components:**
- cupertino_icons ^1.0.8 - iOS-style icons
- google_fonts ^8.0.2 - Typography
- shimmer ^3.0.0 - Loading effects
- flutter_local_notifications ^20.1.0 - Local notifications

**Utilities:**
- uuid ^4.3.3 - Unique ID generation
- ulid ^2.0.0 - Sortable unique IDs
- intl ^0.20.0 - Internationalization
- intl_phone_number_input ^0.7.5 - Phone input widget
- country_picker ^2.0.27 - Country selection
- path_provider ^2.1.5 - File system paths
- share_plus ^12.0.1 - Share functionality
- url_launcher ^6.3.2 - URL handling
- flutter_dotenv ^6.0.0 - Environment variables
- crypto ^3.0.3 - Cryptographic functions
- encrypt ^5.0.3 - Encryption utilities
- image_picker ^1.1.2 - Camera/gallery access
- shared_preferences ^2.2.2 - Local key-value storage
- flutter_gen ^5.12.0 - Code generation
- dartz ^0.10.1 - Functional programming (Either type)

**PDF Generation (Cloud Functions):**
- pdfkit ^0.17.2 - Server-side PDF generation

## Configuration

**Environment:**
- `.env` file for local API overrides (API_HOST, API_PORT)
- `flutter_dotenv` loads environment variables at runtime

**Firebase Config:**
- `lib/firebase_options.dart` - Firebase platform configurations (iOS, Android, Web)
- `firebase.json` - Firebase project configuration

**Firestore Rules:**
- `firestore.rules` - Database security rules
- `firestore.indexes.json` - Firestore composite indexes

**Storage Rules:**
- `storage.rules` - Firebase Storage security rules

**Code Quality:**
- `analysis_options.yaml` - Dart analyzer configuration (flutter_lints)
- TypeScript `tsconfig.json` for functions (strict mode, ES2020 target)

## Platform Requirements

**Development:**
- Flutter SDK ^3.9.2
- Dart SDK ^3.9.2
- Node.js 20 (for Firebase Functions)
- Firebase CLI
- Android Studio / Xcode (native development)

**Production:**
- iOS 12.0+
- Android API 21+ (Android 5.0)
- Firebase project with Firestore, Auth, Storage, Messaging enabled

---

*Stack analysis: 2026-05-10*
