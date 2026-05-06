---
title: ARCHITECTURE
date: 2026-05-06
---

# Architecture

## Overview

FixIt follows a **layered architecture** with Provider for state management, GoRouter for navigation, and Firebase for backend services. The app is structured around service-oriented design with clear separation between UI, business logic, and data access.

---

## Architecture Pattern

### Provider + ChangeNotifier

- **State Management**: `provider: ^6.1.1` with `ChangeNotifier`
- **Primary Provider**: `UserProvider` in `frontend/lib/providers/user_provider.dart`
- **Pattern**: UserProvider manages authentication state, theme, locale, and user profile

```dart
// main.dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => UserProvider()..tryAutoLogin()),
  ],
  child: const MyApp(),
)
```

### GoRouter for Navigation

- **Routing**: Declarative routing with `go_router: ^17.1.0`
- **Redirect Logic**: Authentication-based redirects
- **Observers**: FirebaseAnalyticsObserver for tracking

---

## Layer Structure

```
lib/
├── main.dart              # Entry point, app initialization
├── firebase_options.dart  # Firebase config
├── providers/             # State management
│   └── user_provider.dart
├── screens/               # UI screens (pages)
├── services/              # Business logic & data access
├── models/                # Data models
├── widgets/               # Reusable UI components
├── theme/                 # App theming
├── utils/                 # Utility functions
└── l10n/                  # Localization
```

---

## Data Flow

### Service Pattern

Each data domain has a corresponding service class:

- **Order**: `firestore_order_service.dart` → Firestore
- **Client**: `firestore_client_service.dart` → Firestore
- **Technician**: `firestore_technician_service.dart` → Firestore
- **Quotation**: `firestore_quotation_service.dart` → Firestore
- **Inventory**: `firestore_inventory_service.dart` → Firestore
- **Execution**: `firestore_execution_service.dart` → Firestore
- **Equipment**: `firestore_equipment_service.dart` → Firestore
- **Checklist**: `firestore_checklist_service.dart` → Firestore
- **Notification**: `firestore_notification_service.dart` → Firestore

### Model → Service → Screen Flow

1. **Model** (`lib/models/*.dart`): Data classes with JSON serialization
2. **Service** (`lib/services/firestore_*.dart`): Firestore CRUD operations
3. **Screen** (`lib/screens/*.dart`): UI consumption via Provider

---

## Key Abstractions

### Firestore Helper

- **File**: `frontend/lib/services/firestore_helper.dart`
- **Purpose**: Common Firestore utilities (batch writes, transactions)

### Order Event Utils

- **File**: `frontend/lib/services/order_event_utils.dart`
- **Purpose**: Order state machine logic, event handling

---

## Authentication Flow

1. App starts → `UserProvider.tryAutoLogin()`
2. Check stored credentials
3. If valid → set authenticated state
4. Router redirect checks `userProvider.isAuthenticated`
5. Unauthenticated → redirect to `/login`

---

## Entry Points

### Frontend
- **Main**: `frontend/lib/main.dart`
- **Routes**: Defined in GoRouter (lines 73-113 in main.dart)

### Backend
- **Entry**: `functions/src/index.ts`
- **Triggers**: HTTP, Firestore events, pub/sub

---

## Theming

- **Theme**: `frontend/lib/theme/app_theme.dart`
- **Colors**: `frontend/lib/theme/app_colors.dart`
- **Typography**: `frontend/lib/theme/app_typography.dart`
- **Pattern**: Light/dark theme with user preference (themeMode)

---

## Offline Support

### Firestore
- Persistence enabled with unlimited cache
- Automatic sync when online

### Map Tiles
- `flutter_map_tile_caching` with ObjectBox
- Downloaded tiles available offline

---

## Backend Architecture (Cloud Functions)

```
functions/src/
├── index.ts              # Main entry
├── analytics/            # Analytics calculations
│   └── calculateMTBF.ts
└── notifications/        # Push notification handling
```

---

## Data Models

Key models in `frontend/lib/models/`:
- `order.dart` — Service order
- `user_profile.dart` — User/technician profile
- `client.dart` — Client data
- `technician.dart` — Technician data
- `quotation.dart` — Quotation/estimate
- `inventory_item.dart` — Inventory items
- `execution_models.dart` — Execution flow data
- `order_event.dart` — Order state events
- `local_photo.dart` — Photo metadata