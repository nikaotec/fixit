# Codebase Structure

**Analysis Date:** 2026-05-10

## Directory Layout

```
fixit/
├── frontend/                    # Flutter application
│   └── lib/
│       ├── main.dart           # App entry point
│       ├── firebase_options.dart # Firebase configuration
│       │
│       ├── core/               # Shared infrastructure
│       │   ├── di/             # Dependency injection
│       │   └── error/          # Error handling (failures, exceptions)
│       │
│       ├── domain/             # Business logic layer
│       │   ├── entities/       # Business entities
│       │   ├── repositories/   # Repository interfaces
│       │   ├── usecases/        # Business use cases
│       │   └── value_objects/   # Value objects (IDs, enums)
│       │
│       ├── data/               # Data layer
│       │   ├── mappers/        # Firestore ↔ Entity mappers
│       │   ├── models/         # Data transfer objects
│       │   └── repositories/   # Repository implementations
│       │
│       ├── presentation/       # Presentation layer (partial)
│       │   ├── screens/        # Screen widgets
│       │   ├── providers/       # State management
│       │   └── widgets/        # Reusable UI components
│       │
│       ├── screens/            # Screen widgets (legacy location)
│       ├── providers/          # State management providers
│       ├── widgets/            # Reusable UI components
│       ├── services/           # Application services
│       ├── models/             # Data models
│       ├── theme/              # App theming
│       ├── utils/             # Utility functions
│       └── l10n/               # Localization (12 languages)
│
├── functions/                  # Firebase Cloud Functions
├── design-system/              # Design system assets
├── .env                        # Environment variables
└── firebase.json              # Firebase configuration
```

## Directory Purposes

### `frontend/lib/core/` - Shared Infrastructure

- **Purpose:** Cross-cutting concerns used throughout the app
- **Contains:** DI setup, error handling, configuration
- **Key files:** `injection.dart`, `failures.dart`, `exceptions.dart`

### `frontend/lib/domain/` - Business Logic Layer

- **Purpose:** Pure business rules, no external dependencies
- **Contains:** Entities, repository interfaces, use cases, value objects
- **Key files:**
  - `entities/order/order_entity.dart` - Order business entity
  - `repositories/order_repository.dart` - Repository interface
  - `usecases/order/get_orders_usecase.dart` - Example use case

### `frontend/lib/data/` - Data Layer

- **Purpose:** Implementation of repository interfaces, data mapping
- **Contains:** Firestore implementations, entity mappers
- **Key files:**
  - `repositories/firestore_order_repository.dart` - Firestore implementation
  - `mappers/order_mapper.dart` - Firestore ↔ Entity conversion

### `frontend/lib/presentation/` - Presentation Layer (Partial)

- **Purpose:** Route-specific screens and widgets
- **Contains:** Route screen, route widgets, route provider
- **Note:** Most screens remain in `screens/` for backward compatibility

### `frontend/lib/screens/` - Screen Widgets

- **Purpose:** Full-page UI components
- **Contains:** 28 screen files covering all app features
- **Key screens:**
  - `dashboard_screen.dart` - Main dashboard
  - `service_orders_screen.dart` - Order list
  - `execution_flow_screen.dart` - Field execution
  - `checklist_screen.dart` - Checklist management

### `frontend/lib/services/` - Application Services

- **Purpose:** Infrastructure services (Firebase, AI, Maps, PDF)
- **Contains:** 29 service files
- **Key services:**
  - `firestore_order_service.dart` - Order persistence
  - `ollama_service.dart` - AI integration
  - `geojson_service.dart` - Map data
  - `pdf_generator_service.dart` - PDF generation

### `frontend/lib/widgets/` - Reusable UI Components

- **Purpose:** Composable UI elements
- **Contains:** 16 widget files
- **Key widgets:**
  - `ai_suggestion_modal.dart` - AI suggestions
  - `route_map_widget.dart` - Map display
  - `signature_pad_widget.dart` - Signature capture
  - `shimmer_loading.dart` - Loading states

## Key File Locations

### Entry Points

- `frontend/lib/main.dart` - App entry point with Firebase init, routing, providers

### Configuration

- `frontend/lib/firebase_options.dart` - Firebase platform configuration
- `frontend/pubspec.yaml` - Flutter dependencies
- `.env` - Environment variables

### Core Logic

- `frontend/lib/core/di/injection.dart` - DI setup with GetIt
- `frontend/lib/core/error/failures.dart` - Failure types

### Business Logic

- `frontend/lib/domain/entities/order/order_entity.dart` - Order entity
- `frontend/lib/domain/repositories/order_repository.dart` - Repository interface
- `frontend/lib/domain/usecases/order/` - Order use cases

### Data Layer

- `frontend/lib/data/repositories/firestore_order_repository.dart` - Firestore implementation
- `frontend/lib/data/mappers/order_mapper.dart` - Data mapper

### State Management

- `frontend/lib/providers/user_provider.dart` - Auth state (390 lines)
- `frontend/lib/providers/order_provider.dart` - Order state
- `frontend/lib/providers/client_provider.dart` - Client state
- `frontend/lib/providers/route_provider.dart` - Route state

### Screens

- `frontend/lib/screens/dashboard_screen.dart` - Main dashboard (37574 bytes)
- `frontend/lib/screens/create_service_order_screen.dart` - Order creation (46167 bytes)
- `frontend/lib/screens/execution_flow_screen.dart` - Execution workflow (40532 bytes)

## Naming Conventions

### Files

- **Screens:** `*_screen.dart` (e.g., `dashboard_screen.dart`)
- **Widgets:** `*_widget.dart` or `*.dart` (e.g., `order_route_card.dart`)
- **Providers:** `*_provider.dart` (e.g., `user_provider.dart`)
- **Services:** `*_service.dart` (e.g., `firestore_order_service.dart`)
- **Mappers:** `*_mapper.dart` (e.g., `order_mapper.dart`)
- **Repositories:** `firestore_*_repository.dart`
- **UseCases:** `*_usecase.dart`

### Classes

- **Entities:** `*Entity` (e.g., `OrderEntity`)
- **Value Objects:** PascalCase (e.g., `OrderId`, `OrderStatus`)
- **Providers:** `*Provider` (e.g., `UserProvider`)
- **Repositories:** `Firestore*Repository` or `*Repository`
- **Mappers:** `*Mapper` (e.g., `OrderMapper`)

### Variables and Methods

- camelCase for variables and methods
- PascalCase for classes and enums
- SCREAMING_SNAKE_CASE for static const values

## Where to Add New Code

### New Feature/Entity

1. **Domain Layer** - Create entity in `domain/entities/{entity}/`
2. **Value Objects** - Add in `domain/value_objects/`
3. **Repository Interface** - Define in `domain/repositories/`
4. **UseCases** - Add business logic in `domain/usecases/{entity}/`
5. **Data Layer** - Implement repository in `data/repositories/`
6. **Mapper** - Create in `data/mappers/`
7. **Service** - Optional service in `services/`
8. **Screen** - UI in `screens/`
9. **Provider** - State in `providers/`
10. **DI** - Register in `core/di/injection.dart`

### New Screen

1. Create in `screens/{feature}_screen.dart`
2. Register route in `main.dart` GoRouter config
3. Add provider if needed in `providers/`

### New Widget

1. Create in `widgets/{feature}_{name}_widget.dart`
2. Export from `widgets/` if reusable

### New Service

1. Create in `services/{feature}_service.dart`
2. Register in `core/di/injection.dart`

### New UseCase

1. Create in `domain/usecases/{feature}/{action}_usecase.dart`
2. Register factory in `core/di/injection.dart`

## Special Directories

### `l10n/`

- **Purpose:** Internationalization/localization files
- **Generated:** Yes (flutter_gen)
- **Contains:** 12 language files (en, pt, es, fr, it, de, zh, ko, ja, hi, fil, th)
- **Arb file:** `l10n.yaml` configuration

### `theme/`

- **Purpose:** App theming (colors, typography)
- **Contains:** `app_theme.dart`, `app_colors.dart`, `app_typography.dart`

### `core/error/`

- **Purpose:** Centralized error handling
- **Contains:** Failure classes, exception mapper

### `core/di/`

- **Purpose:** Dependency injection setup
- **Contains:** `injection.dart` with GetIt configuration

---

*Structure analysis: 2026-05-10*