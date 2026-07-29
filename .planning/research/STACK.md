# Technology Stack for Refactoring

**Project:** FixIt Flutter App Refactoring
**Researched:** 2026-05-06

## Recommended Stack

### Core Framework
| Technology | Version | Purpose | Why |
|------------|---------|---------|-----|
| Flutter | 3.x | UI Framework | Existing - maintain consistency |
| Dart | 3.x | Language | Existing - maintain consistency |

### State Management
| Technology | Version | Purpose | Why |
|------------|---------|---------|-----|
| Provider | ^6.x | State Management | Existing - minimal migration effort |
| Riverpod | ^2.x | Alternative | Consider for future - better testability |

### Architecture & DI
| Technology | Version | Purpose | Why |
|------------|---------|---------|-----|
| get_it | ^8.x | Dependency Injection | Simple, mature, Flutter-friendly |
| injectable | ^2.x | Code Generation | Works well with get_it, generates DI code |
| equatable | ^2.x | Value Equality | For entities and value objects |

### Testing
| Technology | Version | Purpose | When to Use |
|------------|---------|---------|-------------|
| flutter_test | SDK | Unit/Widget testing | All tests |
| mocktail | ^1.x | Mocking | Non-Firebase dependencies |
| fake_cloud_firestore | ^3.x | Firestore mock | Service tests requiring Firestore |
| mockito | ^5.x | Code generation mocks | Complex service mocks |
| integration_test | SDK | E2E testing | Critical user flows |

### Additional Dependencies
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| flutter_riverpod | ^2.x | Alternative state | If migrating from Provider |
| freezed | ^2.x | Immutable classes | For complex entities with copyWith |
| json_serializable | ^6.x | JSON serialization | For data layer models |

## Alternatives Considered

| Category | Recommended | Alternative | Why Not |
|----------|-------------|-------------|---------|
| DI | get_it | Riverpod (provider) | Provider already in use, lower migration cost |
| Testing mocks | mocktail | mockito | No code generation needed for simple mocks |
| Entity classes | Manual (equatable) | freezed | More setup, but better for complex entities |
| State management | Provider | Riverpod | Riverpod has better testability but adds migration cost |

## Installation

```bash
# Core dependencies
flutter pub add provider equatable get_it

# Testing dependencies (dev)
flutter pub add --dev flutter_test mocktail fake_cloud_firestore mockito build_runner

# Optional - for complex entities
flutter pub add freezed json_serializable
flutter pub add --dev freezed_annotation json_annotation
```

## Sources

- [get_it package](https://pub.dev/packages/get_it)
- [mocktail package](https://pub.dev/packages/mocktail)
- [fake_cloud_firestore](https://pub.dev/packages/fake_cloud_firestore)
- [Flutter testing documentation](https://docs.flutter.dev/testing)
- [Clean Architecture in Flutter](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)