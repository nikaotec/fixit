---
title: CONCERNS
date: 2026-05-06
---

# Technical Debt & Concerns

## Overview

Documented areas of technical concern, technical debt, and potential issues in the codebase.

---

## High Priority Concerns

### 1. No Code Generation for Models

**Issue**: Models use manual JSON serialization instead of code generation.
- No `freezed` for immutable data classes
- No `json_serializable` for JSON conversion
- Manual `toJson()` / `fromJson()` in each model

**Impact**: More boilerplate code, harder to maintain, no runtime safety.

**Affected files**:
- `frontend/lib/models/order.dart`
- `frontend/lib/models/user_profile.dart`
- All other model files

---

### 2. No Comprehensive Error Handling

**Issue**: Services throw generic `Exception` without specific error types.
- No custom exception classes
- No error codes for UI feedback
- Limited retry logic

**Impact**: Poor user experience on failures, hard to debug.

**Example**:
```dart
// Current
throw Exception('Failed to fetch orders: $e');

// Should be
throw OrderServiceException(code: OrderErrorCode.fetchFailed, message: ...);
```

---

### 3. Test Coverage Gaps

**Issue**: Limited test coverage beyond basic service tests.
- No widget tests documented
- No tests for screens
- No tests for edge cases (offline, timeout, etc.)

**Impact**: Risk of regressions, hard to refactor safely.

---

### 4. Large Screen Files

**Issue**: Some screens are large with complex UI logic.
- `execution_flow_screen.dart` likely has thousands of lines
- `dashboard_screen.dart` may be monolithic
- Business logic embedded in UI

**Impact**: Hard to maintain, difficult to test, poor separation of concerns.

---

## Medium Priority Concerns

### 5. State Management Complexity

**Issue**: Single `UserProvider` may become a god object.
- Handles auth, theme, locale, user profile
- May need splitting into domain-specific providers

**Risk**: As app grows, provider becomes harder to maintain.

---

### 6. No Offline-First Architecture for All Data

**Issue**: Offline support exists (Firestore persistence, map tiles) but not consistent.
- Some services may not handle offline gracefully
- No clear offline/online mode indicator for all features

**Affected**: Order creation, quotation editing, inventory updates

---

### 7. Hardcoded Values

**Issue**: Some values are hardcoded instead of configurable.
- Firestore collection names in service code
- Configuration values in widgets

**Impact**: Less flexibility for multi-tenant or environment-specific setups.

---

### 8. No API Versioning for Cloud Functions

**Issue**: Cloud Functions have no explicit versioning.
- Direct function calls without versioning strategy
- Breaking changes hard to manage

**Impact**: Risk of breaking mobile app when functions change.

---

## Low Priority Concerns

### 9. Analytics Scattered

**Issue**: Analytics tracking likely incomplete or inconsistent.
- `analytics_service.dart` exists but unclear coverage
- `FirebaseAnalyticsObserver` in router but limited custom events

**Impact**: Limited insight into user behavior and app performance.

---

### 10. No Dependency Injection Framework

**Issue**: Manual service instantiation in screens.
- No `get_it` or similar DI container
- Services created directly in widgets

**Impact**: Harder to mock in tests, less flexibility for different environments.

---

### 11. Potential Memory Leaks

**Issue**: Unclear if all StreamControllers, listeners are properly disposed.
- Firestore listeners in screens
- Push notification callbacks

**Risk**: Memory growth over time, especially in long-running sessions.

---

### 12. Security Rules Not Reviewed

**Issue**: `firestore.rules` and `storage.rules` exist but not analyzed.
- May have overly permissive rules
- Potential for data exposure

**Action**: Audit security rules before production.

---

## Documentation Gaps

### Missing Documentation
- No architecture decision records (ADRs)
- No API contracts for Cloud Functions
- No runbook for deployment/operations
- No onboarding guide for new developers

---

## Known Issues (Runtime)

### Issue: .env Loading

**File**: `main.dart` (lines 33-37)
```dart
try {
  await dotenv.load(fileName: '.env');
} catch (_) {
  // Ignore missing .env in non-dev environments.
}
```

**Concern**: Silent failures may hide configuration issues in production.

---

### Issue: Unlimited Firestore Cache

**File**: `main.dart` (lines 40-43)
```dart
firestore.settings = const Settings(
  persistenceEnabled: true,
  cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
);
```

**Concern**: Could lead to excessive storage usage on device.

---

## Recommendations

1. **High**: Add `freezed` + `json_serializable` for models
2. **High**: Create custom exception types for services
3. **High**: Expand test coverage (widgets, edge cases)
4. **Medium**: Split `UserProvider` into domain providers
5. **Medium**: Implement offline-first pattern consistently
6. **Medium**: Audit security rules
7. **Low**: Add dependency injection
8. **Low**: Document Cloud Functions API contract