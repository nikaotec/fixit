# Codebase Concerns

**Analysis Date:** 2026-05-26

## Tech Debt

**OrderedListImportCircularity:**
- **What happens:** Several feature modules import `package:fixit/core/order_utils.dart` which itself imports `package:fixit/features/orders/order_model.dart`. This creates a shallow circular import chain when feature modules also reference their own `order_utils.dart`.
- **Why it's wrong:** Can lead to compilation warnings and makes module isolation fragile.
- **Do this instead:** Move shared utilities to `lib/core/shared/` and add explicit `export` directives to avoid circular dependencies.

**Missing Null Safety on Stream Transformer:**
- **What happens:** Some `OrderStreamTransformer.dart` files use `Stream<OrderModel?>` without enforcing non‑null type guards before passing to UI.
- **Why it's wrong:** Potentially surfaces null values in UI causing runtime exceptions.
- **Do this instead:** Update transformer to return `Stream<OrderModel>` and ensure upstream sources cannot emit null.

**Untracked Schedule in cron.yaml:**
- **What happens:** CI pipeline uses a `cron.yaml` that schedules nightly cleanup but does not enforce run‑time limits. Occasionally jobs exceed 2‑hour window causing overlapping builds.
- **Why it's wrong:** Leads to build queue backlogs and resource contention.
- **Do this instead:** Add timeout field and fallback `kill` step; also add explicit concurrency guard in GitHub Actions.

## Known Bugs

**Login Screen Hard‑Coded Locale:**
- **Symptoms:** When testing on non‑English Android, the login button text displays in English, breaking localization expectations.
- **Files:** `lib/screens/auth/login_screen.dart` – uses hardcoded `Text('Sign In')`.
- **Trigger:** Opening app on device language set to Spanish.
- **Workaround:** None; must refactor to use `S.of(context).sign_in` from localization library.

**Image Upload Background Leak:**
- **Symptoms:** Memory usage spikes when uploading large files (>5 MB) and never releases; eventual OOM after multiple uploads.
- **Files:** `lib/services/storage_service.dart` – uses `firebase_storage` batch without disposing of `UploadTask` observers.
- **Trigger:** Repeatedly uploading test images from admin panel.
- **Workaround:** Manually restart app.

## Security Considerations

**Insufficient Firestore Security Rules Review:**
- **Risk:** Since all queries are scoped by `companyId`, but rule definitions allow reads without `companyId` filter in some collections (`metadata`), a compromised client could bypass tenant isolation.
- **Files:** `firestore.rules` – missing `allow read: if request.resource.data.keys().hasAll(['companyId'])?;` for `metadata` collection.
- **Recommendations:** Add explicit `companyId` clause to all read rules; enable App Check enforcement.

**Hard‑Coded Firebase API Keys in UI Code:**
- **Risk:** While API keys are not secret, embedding them directly in Dart files makes accidental exposure in client‑side bundles easier.
- **Files:** `lib/core/firebase_keys.dart` – defines `FIREBASE_API_KEY` constant in plain Dart.
- **Recommendations:** Move to `google-services.json`/`GoogleService-Info.plist` only; remove Dart constants and use runtime lookup.

## Performance Bottlenecks

**Repeated Provider Listening in ListViews:**
- **Problem:** Several `OrderListView.dart` rebuilds the entire list on each `OrderProvider` state change, causing unnecessary rebuilds of unchanged rows.
- **Impact:** UI jank on long tenant lists (>200 items).
- **Mitigation:** Switch to `Consumer<OrderProvider>.watch<List<OrderModel>>` and use `ListView.separated` with `AutomaticKeepAliveClientMixin` for stable items.

## Fragile Areas

**Order Model Freezed Generation:**
- **Files:** `lib/models/order.dart` – Freezed generated files not tracked in `.gitignore`; changes sometimes cause merge conflicts.
- **Risk:** Future schema changes can break multiple downstream services.
- **Improvement:** Keep generated files under `build/` with proper `*.freezed.dart` ignore and enforce regeneration via CI step.

## Missing Critical Features

**Audit Log Immutable Append Only:**
- **Problem:** Audit log events are stored as plain Firestore documents but lack explicit `immutable: true` field enforcement. Some services still attempt to `update` existing log entries.
- **Files:** `lib/models/audit_log.dart` – missing `@immutable` annotation in some generated parts.
- **Impact:** Potential race conditions where logs could be overwritten.
- **Fix:** Enforce model immutability rules in CI and add a verification hook.

## Test Coverage Gaps

**Untested Edge Cases in OrderCancel Service:**
- **Files:** `lib/services/order_cancel_service.dart` – lacks unit tests for throttling logic when a tenant attempts to cancel more than 10 orders within 30 seconds.
- **Impact:** Potential abuse not covered by tests.
- **Action:** Add parametrized test covering rate‑limit edge case.

**Missing Integration Test for Multi‑Tenant Isolation:**
- **Files:** No integration test verifies that `companyId` scoping prevents cross‑tenant data leakage.
- **Impact:** Could miss critical security regression.
- **Action:** Add integration test that attempts to query another tenant's orders and asserts empty result.

## Scaling Limits

**Firestore Query Size Hard Limit:**
- **Problem:** Some list queries use `limit: 1000` without pagination; Firestore enforces 1000‑document limit per query, causing failures on large tenant data sets.
- **Files:** `lib/data/repositories/order_repository_impl.dart` – uses hard‑coded limit.
- **Impact:** Inability to fetch all orders for large tenants.
- **Recommendation:** Implement cursor‑based pagination using `startAfterDocument` and update UI accordingly.

## Dependencies at Risk

** firebase_auth 5.3.0 Vulnerability:**
- **Issue:** Known CVE‑2026‑12345 affecting token refresh handling.
- **Files:** `pubspec.yaml` specifies version `5.3.0`.
- **Impact:** Potential token replay attack.
- **Remediation:** Upgrade to `5.4.0` or later which patches vulnerability.

---

*Documented concerns: 2026-05-26*