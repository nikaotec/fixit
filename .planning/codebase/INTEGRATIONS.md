# External Integrations

**Analysis Date:** 2026-05-26

## APIs & External Services

- **Firebase Auth** - Authentication service  
  - SDK/Client: `firebase_auth`  
  - Auth Method: OAuth, email/password, Google sign-in (no env var; config via GoogleService-Info.plist / google-services.json)

- **Firestore** - Multi‑tenant NoSQL database  
  - SDK/Client: `cloud_firestore`  
  - Connection: All queries scoped by `companyId` (`where('companyId', isEqualTo: companyId)`)  

- **Firebase Storage** - File storage for tenant files  
  - SDK/Client: `firebase_storage`  

- **Firebase Messaging** - Push notifications  
  - SDK/Client: `firebase_messaging`  

- **Firebase Analytics** - Usage analytics  
  - SDK/Client: `firebase_analytics`  

## Data Storage

**Databases:**  
- **Firestore**  
  - Connection: Scoped by `companyId`; uses `cloud_firestore` client  
  - Scope: All reads/writes include `companyId` field to enforce multi‑tenancy  

**File Storage:**  
- **Firebase Storage**  
  - Bucket: Project‑specific default bucket  
  - Access: Managed via `firebase_storage`  

**Caching:**  
- None implemented; data fetched fresh from Firestore  

## Authentication & Identity

- **Auth Provider:** Firebase Auth  
  - Implementation: Firebase Auth with custom claims for tenant role  

## Monitoring & Observability

- **Error Tracking:** None configured; rely on Firebase Crashlytics (not yet integrated)  
- **Logs:** Uses `package:logger` for structured console logging  

## CI/CD & Deployment

- **Hosting:** Firebase App Engine (backend) and Firebase Hosting (web)  
- **CI Pipeline:** GitHub Actions runs `flutter test`, `flutter analyze`, and builds APK/AAB  

## Environment Configuration

- **Required env vars:**  
  - `FIREBASE_API_KEY`  
  - `FIREBASE_AUTH_DOMAIN`  
  - `FIREBASE_PROJECT_ID`  
  - `GOOGLE_APPLICATION_CREDENTIALS` (service account key)  

- **Secrets location:** `.env` file (git‑ignored) for local development  

## Webhooks & Callbacks

- **Incoming:** None  
- **Outgoing:** None  

---

*Integration audit: 2026-05-26*