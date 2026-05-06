---
title: INTEGRATIONS
date: 2026-05-06
---

# External Integrations

## Overview

FixIt integrates with multiple external services for authentication, mapping, notifications, and document processing.

---

## Firebase Services

### Authentication
- **Provider**: Firebase Auth
- **Methods**:
  - Google Sign-In (`google_sign_in: ^7.2.0`)
  - Email/password (via Firebase Auth)
- **File**: `frontend/lib/services/google_auth_service.dart`

### Firestore (Database)
- **Type**: Cloud Firestore (NoSQL)
- **Features**:
  - Offline persistence enabled
  - Unlimited cache size
  - Real-time listeners
- **Key collections**: `orders`, `users`, `technicians`, `clients`, `checklists`, `quotations`, `inventory`

### Cloud Storage
- **Provider**: Firebase Storage
- **Use cases**:
  - Photo uploads
  - Signature storage
  - PDF storage
- **Service**: `frontend/lib/services/storage_service.dart`

### Cloud Functions
- **Type**: HTTP-triggered functions
- **Use cases**:
  - PDF generation for service orders
  - Analytics calculations (MTBF)
  - Push notification handling
- **Location**: `functions/src/`

### Push Notifications
- **Provider**: Firebase Cloud Messaging (FCM)
- **Service**: `frontend/lib/services/push_notification_service.dart`
- **Background handler**: Defined in `main.dart`

### Analytics
- **Provider**: Firebase Analytics
- **Observer**: `FirebaseAnalyticsObserver` in router
- **Service**: `frontend/lib/services/analytics_service.dart`

---

## Google Services

### Google Maps & Location
- **Map rendering**: `flutter_map` (OpenStreetMap)
- **Offline caching**: `flutter_map_tile_caching` with ObjectBox
- **Geocoding**: Custom service using OSM Nominatim
- **Location**: `geolocator` for GPS
- **Files**:
  - `frontend/lib/services/geojson_service.dart`
  - `frontend/lib/services/geocoding_service.dart`
  - `frontend/lib/widgets/company_map_widget.dart`

### Google Sign-In
- **Package**: `google_sign_in: ^7.2.0`
- **File**: `frontend/lib/services/google_auth_service.dart`

### Google ML Kit
- **Use case**: OCR for document scanning
- **Package**: `google_mlkit_text_recognition: ^0.15.1`

---

## Document & Media

### QR/Barcode Scanning
- **Package**: `mobile_scanner: ^7.2.0`
- **Widget**: `frontend/lib/widgets/equipment_qr_dialog.dart`

### Digital Signatures
- **Package**: `signature: ^6.3.0`
- **Widget**: `frontend/lib/widgets/signature_pad_widget.dart`

### PDF Generation
- **Client-side**: `pdf: ^3.11.3` via `pdf_generator_service.dart`
- **Server-side**: `pdfkit` in Cloud Functions

### PDF Printing/Sharing
- **Package**: `printing: ^5.14.2`
- **Service**: `frontend/lib/services/quotation_pdf_service.dart`

### Image Handling
- **Capture**: `image_picker: ^1.1.2`
- **Compression**: `flutter_image_compress: ^2.3.0`
- **Widgets**: `mandatory_photo_widget.dart`

### Voice Input
- **Package**: `speech_to_text: ^7.3.0`
- **Service**: `frontend/lib/services/speech_service.dart`

---

## Local Storage

### SharedPreferences
- **Use**: User preferences, theme, locale
- **Provider**: `shared_preferences: ^2.2.2`

### ObjectBox (Map Tiles)
- **Use**: Offline map tile storage
- **Backend**: `flutter_map_tile_caching: ^10.1.1`
- **Initialized**: In `main.dart` via `FMTCObjectBoxBackend`

---

## Security

### Encryption
- **Package**: `encrypt: ^5.0.3`
- **Use**: Sensitive data in local storage

### Environment Variables
- **Package**: `flutter_dotenv: ^6.0.0`
- **File**: `frontend/.env`

---

## Other Integrations

### Share (External Apps)
- **Package**: `share_plus: ^12.0.1`
- **Use**: Share PDFs via email/messenger

### URL Launcher
- **Package**: `url_launcher: ^6.3.2`
- **Use**: Open external links (phone calls, emails, maps)

### Device Info
- **Package**: `device_info_plus: ^12.3.0`
- **Service**: `frontend/lib/services/device_service.dart`

---

## Network

### HTTP Client
- **Package**: `http: ^1.2.2`
- **Use**: External API calls (geocoding, affiliate search)

### Phone Number Input
- **Package**: `intl_phone_number_input: ^0.7.5`
- **Use**: International phone number formatting

### Country Picker
- **Package**: `country_picker: ^2.0.27`
- **Use**: Country selection UI

---

## Notifications (Local)

### Local Notifications
- **Package**: `flutter_local_notifications: ^20.1.0`
- **Service**: `frontend/lib/services/local_notification_service.dart`
- **Use**: In-app scheduled notifications

---

## Analytics Calculations (Backend)

### MTBF Calculation
- **Type**: Firebase Cloud Function
- **File**: `functions/src/analytics/calculateMTBF.ts`
- **Use**: Mean Time Between Failures calculation