---
title: CONVENTIONS
date: 2026-05-06
---

# Coding Conventions

## Overview

The FixIt codebase follows Flutter and Dart best practices with some project-specific patterns.

---

## Code Style

### Linting
- **Config**: `frontend/analysis_options.yaml`
- **Base**: `package:flutter_lints/flutter.yaml`
- **Custom rules**: None (using defaults)

### Naming

| Type | Convention | Example |
|------|------------|---------|
| Files | snake_case | `firestore_order_service.dart` |
| Classes | PascalCase | `class FirestoreOrderService` |
| Methods/Variables | camelCase | `getOrders()` |
| Private methods | _camelCase | `_fetchData()` |
| Constants | camelCase | `maxRetries` |
| Enums | PascalCase | `enum OrderStatus` |

### Imports
- Grouped: Dart, Flutter, Packages, Project
- Sorted alphabetically within groups

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/order.dart';
import '../services/firestore_order_service.dart';
```

---

## Project Patterns

### Services

Each Firestore collection has a dedicated service:
```dart
class FirestoreOrderService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  
  Future<List<Order>> getOrders() async { ... }
  Future<void> createOrder(Order order) async { ... }
  // etc.
}
```

### Models

Data models with JSON serialization:
```dart
@freezed
class Order with _$Order {
  const factory Order({
    required String id,
    required String title,
    OrderStatus? status,
  }) = _Order;
  
  factory Order.fromJson(Map<String, dynamic> json) => _$OrderFromJson(json);
}
```

*Note: Currently using manual JSON, not freezed*

### State Management

Provider with ChangeNotifier:
```dart
class UserProvider extends ChangeNotifier {
  bool _isAuthenticated = false;
  
  bool get isAuthenticated => _isAuthenticated;
  
  Future<void> tryAutoLogin() async { ... }
}
```

### Error Handling

Service layer catches and throws:
```dart
Future<List<Order>> getOrders() async {
  try {
    final snapshot = await _db.collection('orders').get();
    return snapshot.docs.map((doc) => Order.fromFirestore(doc)).toList();
  } catch (e) {
    throw Exception('Failed to fetch orders: $e');
  }
}
```

Screens wrap in FutureBuilder or handle via Consumer:
```dart
Consumer<FirestoreOrderService>(
  builder: (context, service, child) {
    return FutureBuilder<List<Order>>(
      future: service.getOrders(),
      builder: (context, snapshot) { ... },
    );
  },
)
```

---

## UI Patterns

### Screens
- StatefulWidgets for screens requiring state
- Scaffold → AppBar → Body structure
- Consistent use of `Consumer` for Provider access

### Widgets
- Reusable widgets in `lib/widgets/`
- Custom design system in `lib/theme/`
- Neumorphic design pattern for certain components

### Theming
- Light and dark theme support
- User preference via `themeMode` in UserProvider
- Consistent color palette in `app_colors.dart`

---

## Architecture Guidelines

### File Organization
```
lib/
  models/      # Data classes
  services/    # Business logic
  screens/     # UI pages
  widgets/     # Reusable components
  providers/   # State management
  theme/       # Theming
  utils/       # Utilities
  l10n/        # Localization
```

### Single Responsibility
- Services handle one domain (orders, clients, etc.)
- Models represent data, not behavior
- Screens handle UI, delegate logic to services

---

## Best Practices

1. **Avoid large screens**: Extract widgets for complex UI
2. **Use const constructors**: Where possible
3. **Handle null safety**: Use `?` and `??` operators
4. **Dispose listeners**: In StatefulWidget.dispose()
5. **Test services**: Unit tests in `test/` directory

---

## Testing

### Unit Tests
- Location: `frontend/test/`
- Framework: `flutter_test`
- Mocks: `mocktail`, `fake_cloud_firestore`, `firebase_auth_mocks`

### Integration Tests
- Location: `frontend/integration_test/`
- Framework: `integration_test`

---

## Git Conventions

- Conventional commits (implied by project style)
- Feature branches for new functionality
- No specific commit message format documented