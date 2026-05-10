# Codebase Concerns

**Analysis Date:** 2026-05-10

## Tech Debt

**Incomplete Feature Implementations:**
- Issue: Checklist submission sends data locally but does NOT send to backend
  - Files: `frontend/lib/screens/checklist_screen.dart:307`
  - Impact: Checklists completed in-app are lost/not recorded in system
  - Fix approach: Implement HTTP POST to backend with answers, signature bytes, and photos

- Issue: Certificate image upload feature placeholder
  - Files: `frontend/lib/screens/profile/user_profile_screen.dart:484`
  - Impact: Technicians cannot upload certification documents
  - Fix approach: Implement image picker and Firebase Storage upload

- Issue: Generic placeholder label for scheduled time
  - Files: `frontend/lib/screens/create_service_order_screen.dart:984`
  - Impact: User sees "Horário" instead of proper fallback when time not set
  - Fix approach: Use localized fallback string or hide the field

- Issue: Execution service fetches updated names but doesn't display
  - Files: `frontend/lib/services/firestore_execution_service.dart:448`
  - Impact: Client/technician names may not reflect latest updates
  - Fix approach: Pass updated names to UI layer

**Silent Error Swallowing:**
- Issue: 29 catch blocks use empty catch (`catch (_)`) silently ignoring errors
  - Files: Multiple files including `create_client_screen.dart`, `add_edit_equipment_screen.dart`, `main.dart`
  - Impact: Errors fail silently, users see no feedback, debugging is extremely difficult
  - Fix approach: Implement proper error logging and user-facing error messages

**Debug Code in Production:**
- Issue: 51 print() and debugPrint() statements throughout codebase
  - Files: `google_auth_service.dart`, `firestore_execution_service.dart`, `user_provider.dart`, and many others
  - Impact: Performance degradation, unnecessary logging in production, potential PII exposure
  - Fix approach: Remove debug prints or use proper logging framework with level filtering

**Environment Configuration:**
- Issue: `.env` file included in Flutter assets bundle
  - Files: `frontend/pubspec.yaml:112`
  - Impact: Secrets embedded in app binary could be extracted via reverse engineering
  - Fix approach: Never bundle .env; fetch config from secure remote endpoint at runtime

## Known Bugs

**Authentication Flow Issues:**
- Issue: Google Sign-In errors caught but user not always notified
  - Files: `frontend/lib/services/google_auth_service.dart:63-98`
  - Symptoms: Login appears to hang or silently fails
  - Trigger: Network issues, cancelled auth, Firebase quota exceeded

**Data Persistence Gaps:**
- Issue: Offline data may not sync properly when connection restored
  - Files: `frontend/lib/providers/order_provider.dart`, `client_provider.dart`
  - Symptoms: Orders disappear or duplicate after going online
  - Workaround: Force app restart after offline period

**Geolocation Errors:**
- Issue: Timeout occurs but no fallback to cached location
  - Files: `frontend/lib/screens/create_client_screen.dart:326`
  - Trigger: Poor GPS signal in industrial areas
  - Workaround: Manually enter coordinates

## Security Considerations

**Client-Side Secrets:**
- Risk: Environment variables embedded in app bundle
- Files: `frontend/pubspec.yaml` includes `.env` in assets
- Current mitigation: None - secrets in binary
- Recommendations: Remove .env from assets; use remote config service; implement certificate pinning

**Data Validation:**
- Risk: Form inputs not always validated before Firestore writes
- Files: `create_client_screen.dart`, `create_service_order_screen.dart`
- Current mitigation: Basic null checks
- Recommendations: Add comprehensive input validation with Zod-like schemas

**Firebase Rules:**
- Risk: Unknown - need to verify Firestore security rules
- Files: `frontend/firebase.json` or `firestore.rules`
- Recommendations: Audit rules for proper role-based access control

## Performance Bottlenecks

**Large Screen Files:**
- Problem: create_service_order_screen.dart has 1268 lines
  - Files: `frontend/lib/screens/create_service_order_screen.dart`
  - Cause: Single screen handles all order creation logic
  - Improvement path: Extract to smaller widgets/components

**N+1 Query Pattern:**
- Problem: Each client/technician loads their full profile separately
  - Files: `firestore_client_repository.dart`, `firestore_technician_repository.dart`
  - Cause: No batch loading or proper caching
  - Improvement path: Implement query batching and shared state

**Map Loading:**
- Problem: Heavy map operations in route_screen without pagination
  - Files: `frontend/lib/screens/route_screen.dart`
  - Cause: Loading all markers at once
  - Improvement path: Implement viewport-based marker loading

**Image Processing:**
- Problem: No image compression before upload
  - Files: `firestore_execution_service.dart`, `add_edit_equipment_screen.dart`
  - Impact: Large uploads consume bandwidth and storage
  - Improvement path: Use flutter_image_compress before upload (already in pubspec)

## Fragile Areas

**Provider State Management:**
- Why fragile: No error boundaries - entire app can crash on single provider failure
- Files: `frontend/lib/providers/*.dart`
- Safe modification: Wrap each provider in try-catch, implement state recovery
- Test coverage: No unit tests for provider error states

**Authentication Service:**
- Why fragile: Multiple try-catch blocks that don't propagate errors to UI
- Files: `frontend/lib/services/google_auth_service.dart`
- Safe modification: Return Either<Failure, Success> pattern for all auth operations
- Test coverage: Integration tests exist but no unit tests for error paths

**Repository Layer:**
- Why fragile: Throws generic Exception without context
- Files: `data/repositories/*.dart` (all throw `Exception('Usuário não autenticado')`)
- Safe modification: Create custom exceptions with error codes for different failure modes
- Test coverage: Missing - no mocking of auth state

## Scaling Limits

**Firestore Collections:**
- Current capacity: No pagination implemented on list screens
- Limit: Loads all documents - will hit memory/snapshot limits at ~1000+ orders
- Scaling path: Implement cursor-based pagination with limit(50)

**Image Storage:**
- Current capacity: Unlimited but no cleanup policy
- Limit: Storage costs grow unboundedly
- Scaling path: Implement lifecycle rules and compression

## Dependencies at Risk

**Package: encrypt ^5.0.3**
- Risk: Old version from 2023 - may have vulnerabilities
- Impact: If used for sensitive data encryption
- Migration plan: Check for CVE and update to latest version

**Package: google_mlkit_text_recognition ^0.15.1**
- Risk: Deprecated ML Kit for on-device ML
- Impact: May stop working on newer Android versions
- Migration plan: Migrate to Google ML Kit v2 (new package)

## Missing Critical Features

**Error Handling Infrastructure:**
- Problem: No centralized error handling or crash reporting
- Blocks: Production monitoring, error debugging

**Testing:**
- Problem: No unit tests for business logic
- Blocks: Safe refactoring, confidence in changes

**Offline Mode:**
- Problem: App may crash or behave poorly offline
- Blocks: Field use in areas with poor connectivity

## Test Coverage Gaps

**Untested Areas:**
- All Provider classes - no unit tests
- All Repository classes - no unit tests
- All Service classes (except google_auth_service has integration test)
- Widget tests - only one file in integration_test/

**Risk:** Any refactoring can break core functionality without detection

**Priority:** High - testing infrastructure should be top priority for any new development