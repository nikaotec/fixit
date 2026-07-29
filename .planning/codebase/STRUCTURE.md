# Codebase Structure

**Analysis Date:** 2026-05-26

## Directory Layout

```
lib/
├── widgets/               # Reusable UI components (cobalt themed)
├── screens/               # Feature screens implementing go_router routes
├── features/              # Feature modules (e.g., orders, clients)
├── providers/             # Provider state containers
├── core/                  # Shared utilities, constants, error handling
├── data/                  # Data access layer (datasources, repositories, models)
├── services/              # Business logic services
├── models/                # Immutable domain models (Freezed generated)
└── main.dart              # App entry point, Firebase initialization
```

## Directory Purposes

**`widgets`:**
- Purpose: Reusable UI components (buttons, cards, form fields)
- Contains: Stateless/stateful widgets used across screens
- Key files: `lib/widgets/order_summary_widget.dart`, `lib/widgets/navigation_drawer.dart`

**`screens`:**
- Purpose: Individual feature screens
- Contains: One screen per feature view
- Key files: `lib/screens/order/create_order_screen.dart`, `lib/screens/client/client_list_screen.dart`

**`features`:**
- Purpose: Encapsulated feature modules
- Contains: Subfolders for each domain feature (e.g., `orders/`, `clients/`, `billing/`)
- Key files: `lib/features/orders/order_feature.dart`, `lib/features/clients/client_feature.dart`

**`providers`:**
- Purpose: State management containers using Provider
- Contains: ChangeNotifier/StateNotifier classes
- Key files: `lib/providers/order_provider.dart`, `lib/providers/client_provider.dart`

**`core`:**
- Purpose: Shared utilities and constants
- Contains: Core helpers, enums, extensions, custom exceptions
- Key files: `lib/core/constants.dart`, `lib/core/errors.dart`

**`data`:**
- Purpose: Data access layer
- Contains:
  - `datasources/` (Firebase API wrappers)
  - `repositories/` (business repository interfaces)
  - `models/` (Freezed domain models)
- Key files: `lib/data/datasources/firestore/order_datasource.dart`, `lib/data/repositories/order_repository.dart`, `lib/models/order.dart`

**`services`:**
- Purpose: Business logic services
- Contains: Service classes that orchestrate repository calls
- Key files: `lib/services/order_service.dart`, `lib/services/auth_service.dart`

**`models`:**
- Purpose: Immutable domain models
- Contains: Freezed generated model classes
- Key files: `lib/models/order.dart`, `lib/models/client.dart`

**`main.dart`:**
- Purpose: Application entry point
- Contains: `main()` function, Firebase initialization, go_router configuration
- Key lines: `await Firebase.initializeApp();`, `runApp(MyApp());`

## Naming Conventions

**Files:**
- Feature folders use singular nouns (`order/`, `client/`)  
- Files use PascalCase for Dart files (`CreateOrderScreen.dart`)  
- Provider classes end with `Provider` (`OrderProvider.dart`)  
- Repository interfaces end with `Repository` (`OrderRepository.dart`)  
- Model classes use singular nouns (`OrderModel`) and are generated from Freezed

**Directories:**
- Feature modules use singular feature names (`order/`, `client/`)  
- State management uses `providers/` directory  
- Core utilities use `core/` directory  
- Data layer uses `data/` directory

## Where to Add New Code

**New Feature:**
- Primary code: `lib/features/<feature_name>/` (screens, widgets, providers, repositories)
- Tests: `test/features/<feature_name>/` (if exists)
- Documentation: Update `README.md` with feature overview

**New Component/Module:**
- UI: Add to `lib/widgets/` if reusable, otherwise inside feature folder
- Business logic: Add service in `lib/services/` and repository interface in `lib/data/repositories/`
- State: Add provider in `lib/providers/`

**Utilities:**
- Shared helpers: `lib/core/` (constants, extensions, error classes)

## Special Directories

**`test`:**
- Purpose: Unit and widget test files
- Location: Project root `test/` (contains `shared_test_utils/`, `order_test.dart`, etc.)
- Generated: No

**`lib/main.dart`:**
- Purpose: Entry point for the Flutter application
- Generated: No

---

*Structure analysis: 2026-05-26*