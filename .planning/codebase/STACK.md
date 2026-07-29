# Technology Stack

**Analysis Date:** 2026-05-26

## Languages

**Primary:**
- Dart 3.4.0 - Core language for Flutter application

**Secondary:**
- JavaScript (for web integration) 1.0 - Used in generated web assets

## Runtime

**Environment:**
- Flutter 3.22.0
- Firebase SDK 5.2.0

**Package Manager:**
- Flutter 3.22.0
- Lockfile: pubspec.lock

## Frameworks

**Core:**
- Flutter 3.22.0 - UI toolkit

**State Management:**
- Provider 7.0.0 - Dependency injection and state management

**Navigation:**
- go_router 1.5.0 - Declarative navigation

**Design System:**
- Cobalt Design System - Used for theming and components

**Testing:**
- flutter_test 1.5.0 - Widget testing framework

## Key Dependencies

**Firebase:**
- firebase_core 2.24.0 - Core Firebase SDK
- firebase_auth 5.3.0 - Authentication
- cloud_firestore 5.2.0 - Firestore NoSQL database
- firebase_storage 12.2.0 - File storage
- firebase_messaging 14.3.0 - Push messaging
- firebase_analytics 10.7.0 - Analytics

**Data Modeling:**
- freezed_annotation 2.4.0 - Code generation for immutable models
- equatable 2.7.0 - Equality comparison for immutable objects

## Configuration

**Environment:**
- `.env` configuration file for local development
- `GoogleService-Info.plist` for iOS
- `google-services.json` for Android

**Build:**
- `pubspec.yaml` - Package dependencies
- `flutter pub get` - Dependency resolution

## Platform Requirements

**Development:**
- Flutter SDK 3.22.0
- Dart SDK 3.4.0
- Android Studio Arctic Fox or later
- Xcode 15 or later

**Production:**
- Deployed to Firebase App Engine
- Multi‑tenant isolation enforced by `companyId` scoping in Firestore queries

---

*Stack analysis: 2026-05-26*