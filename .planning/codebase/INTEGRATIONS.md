# External Integrations

**Analysis Date:** 2026-05-10

## Firebase Platform (Primary Backend)

**Firebase Suite:**
- **Services:** Auth, Firestore, Storage, Messaging, Analytics, Cloud Functions
- **Auth Methods:**
  - Email/Password (native Firebase Auth)
  - Google Sign-In (`google_sign_in` package)
  - Anonymous authentication (enabled in Firebase config)
- **Database:** Cloud Firestore (NoSQL)
- **Storage:** Firebase Storage (evidences, execution photos)
- **Push Notifications:** Firebase Cloud Messaging (FCM)
- **Analytics:** Firebase Analytics tracking
- **Cloud Functions:** Node.js 20 functions for server-side logic

**Firebase Configuration:**
- File: `frontend/lib/firebase_options.dart`
- Auth providers: anonymous, emailPassword
- Firestore location: Configured per platform

**Firestore Collections:**
- `users/{uid}` - User profiles
- `companies/{companyId}` - Company data (multi-tenant)
- `companies/{companyId}/serviceOrders/{orderId}` - Service orders
- `companies/{companyId}/executions/{executionId}` - Order executions
- `companies/{companyId}/executions/{executionId}/items/{itemId}` - Execution items
- `companies/{companyId}/executions/{executionId}/evidences/{evidenceId}` - Photo evidences
- `companies/{companyId}/equipment/{id}` - Equipment registry
- `companies/{companyId}/checklists/{id}` - Checklist templates
- `companies/{companyId}/clients/{id}` - Client management
- `companies/{companyId}/quotations/{quotationId}` - Quotations
- `notifications/{notificationId}` - User notifications

**Storage Paths:**
- `/evidences/{orderId}/{executionId}/{fileName}` - Evidence images/videos (50MB max)
- `/execution_photos/{orderId}/{executionId}/{fileName}` - Execution photos (20MB max, images only)

**Cloud Functions (Backend Logic):**
- Location: `functions/`
- Entry: `functions/src/index.ts`
- Functions:
  - `onOrderAssigned` - Triggered when order is assigned
  - `onExecutionFinalized` - Triggered when execution completes
  - `onPendingOrderReminder` - Scheduled reminder for pending orders
  - `calculateMTBF` - Analytics: Mean Time Between Failures

## Maps & Geocoding

**OpenStreetMap:**
- Tile provider: `https://tile.openstreetmap.org/{z}/{x}/{y}.png`
- Offline caching: `flutter_map_tile_caching`
- Used in: `route_map_widget.dart`, `company_map_widget.dart`, order screens

**Nominatim (Geocoding):**
- Service: OpenStreetMap Nominatim API
- Endpoint: `nominatim.openstreetmap.org`
- Usage: Address search, reverse geocoding
- File: `lib/services/geocoding_service.dart`
- User-Agent: FixitApp/1.0

**OSRM (Routing):**
- Service: Project OSRM
- Endpoint: `https://router.project-osrm.org`
- Usage: Route optimization for technicians
- File: `lib/data/repositories/firestore_route_repository.dart`

## AI Services

**Ollama (Local LLM):**
- Endpoint: `http://109.123.240.215:11434` (configurable)
- Model: llama3 (default)
- Usage: AI-powered order summaries, solution suggestions
- Files:
  - `lib/services/ollama_service.dart`
  - `lib/widgets/ai_suggestion_modal.dart`
  - `lib/data/repositories/ai_summary_repository.dart`
- Features:
  - `summarizeProblem()` - Generate problem summaries
  - `generateSuggestions()` - AI troubleshooting suggestions

## External APIs

**ViaCEP (Brazilian Postal Code):**
- Endpoint: `https://viacep.com.br/ws/{cep}/json/`
- Usage: Automatic address filling from Brazilian ZIP codes
- File: `lib/screens/create_client_screen.dart`

**Mercado Livre (Affiliate Links):**
- Endpoint: `https://lista.mercadolivre.com.br/{query}`
- Usage: Part/equipment search affiliate links
- Files:
  - `lib/services/affiliate_search_service.dart`
  - `lib/services/quotation_service.dart`

**Amazon Brazil:**
- Endpoint: `https://www.amazon.com.br/s?k={query}`
- Usage: Alternative parts search

**AliExpress:**
- Endpoint: `https://www.aliexpress.com/wholesale?SearchText={query}`
- Usage: Alternative parts search

**Google.com (Connectivity Check):**
- Endpoint: `https://www.google.com`
- Usage: Offline detection banner
- File: `lib/widgets/offline_banner.dart`

## Device Features

**Camera & Media:**
- `image_picker` - Camera/gallery access
- `mobile_scanner` - QR/barcode scanning via camera
- `google_mlkit_text_recognition` - OCR for text extraction

**Location:**
- `geolocator` - Device GPS location
- `flutter_map` - Map rendering with tile caching

**Voice:**
- `speech_to_text` - Speech-to-text transcription

**Sensors:**
- `device_info_plus` - Device information

## Local Storage

**SharedPreferences:**
- Key-value storage for user preferences
- Used for: voice preferences, local settings

**Path Provider:**
- File system access for PDFs, images

## CI/CD & Deployment

**Hosting:**
- Firebase Hosting (configured via `firebase.json`)
- Firebase CLI for deployment

**Deployment Commands:**
```bash
# Firebase Functions
npm run deploy  # Deploy functions

# Flutter
flutter build apk/ipa
```

**Firestore Security:**
- Company-based multi-tenancy
- Role-based access (ADMIN, technician)
- File: `firestore.rules`

---

*Integration audit: 2026-05-10*
