# Coding Conventions

**Analysis Date:** 2026-05-26

## Naming Patterns

**Files:**
- Use PascalCase for Dart files (e.g., `CreateOrderScreen.dart`, `OrderProvider.dart`)  
- Feature folders use singular nouns (`order/`, `client/`)  

**Functions:**
- Prefix boolean-returning functions with `is` or `has` (`isValidEmail()`, `hasPermission()`)  
- Use verbs for actions (`fetchOrders()`, `createOrder()`)  

**Variables:**
- Prefix public fields with underscore only for private members (`_isLoading`)  
- Use descriptive nouns (`userId`, `orderStatus`) without abbreviations  

**Types:**
- Prefix model classes with singular nouns (`OrderModel`) and use immutable `final` fields only  
- Annotation `@immutable` mandatory on model classes  

## Code Style

**Formatting:**
- `flutter format .` run before commit  
- Use `package:code_builder` generated code for generated files (`*.freezed.dart`)  

**Linting:**
- Enforced via `package:lints` (includes `flutter_lints`)  
- CI step: `flutter analyze` fails build on any warning  

**Import Organization:**
1. Flutter imports (`package:flutter/material.dart`)  
2. Core project imports (`package:fixit/core.dart`)  
3. Feature imports (`package:fixit/features/orders/...`)  
4. Third‑party packages (`package:provider/provider.dart`)  

**Pattern Example:**
```dart
import 'package:flutter/material.dart';
import 'package:fixit/core/logger.dart';
import 'package:fixit/features/orders/order_provider.dart';
```

## Error Handling

**Patterns:**
- Wrap external calls with `try/catch` only at repository boundaries  
- Throw custom extensions of `FixitException` with `ErrorCode` enum  
- Propagate errors upward; UI layers translate to user messages via `ErrorMessage` enum  

**Example:**
```dart
class OrderService {
  Future<OrderModel> createOrder(OrderModel order) async {
    try {
      return await _repository.create(order);
    } on FirebaseException catch (e) {
      Logger.error('Firestore write failed', e);
      throw FixitException.code(ErrorCode.storageWrite);
    }
  }
}
```

## Logging

**Framework:** `package:logger`  
**Patterns:**
- Use singleton `Logger.log('message')` for struct‑ured logs  
- Include `companyId` in log context when relevant  
- Log levels: `info`, `warn`, `error`; avoid `debug` in production builds  

**File Location:** `lib/core/logger.dart`

## Comments

**When to Comment:**
- Complex business logic not self‑explanatory  
- Assumptions about Firestore field existence  
- Migration notes for versioned models  

**JSDoc/TSDoc:**
- Use `@nodoc` for private helpers  
- Annotate public API with `@return`, `@param`  

## Function Design

**Size:** Keep functions ≤ 30 lines; extract private helpers for larger bodies.  
**Parameters:** Limit to ≤ 3 parameters; use parameter objects for >3.  
**Return Values:** Prefer single return type; avoid returning `Map` or `dynamic`.  

## Module Design

**Exports:**  
- Exposes only intended public API via `export 'package:fixit/features/orders/order.dart';`  
- Barrel files (`index.dart`) consolidate feature exports  

**Barrel Files:**  
- Root `lib/features/orders/index.dart` re‑exports sub‑exports for simplicity  
- Avoid deep imports; prefer feature‑level imports in UI code  

## Testing

**Arrange‑Act‑Assert:** Always follow triple‑phase pattern in unit tests.  
**Mocks:** Use `mockito` for repository interfaces; all services accept repository interfaces.  
**Coverage:** CI enforces ≥ 80 % coverage on changed files.  

---

*Convention analysis: 2026-05-26*