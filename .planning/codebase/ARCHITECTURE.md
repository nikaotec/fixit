# Codebase Architecture

## Project Overview

**Project Name:** FixIt - Sistema de Ordem de Serviço
**Type:** Flutter/Firebase Mobile Application
**Platform:** Cross-platform (Android/iOS)

## Technology Stack

- **Frontend:** Flutter (Dart)
- **Backend:** Firebase Serverless
  - Authentication (Google + Email/Password)
  - Firestore (NoSQL, offline-enabled)
  - Storage (images, PDFs)
  - Cloud Messaging (push notifications)
- **State Management:** Provider
- **Navigation:** GoRouter
- **Offline:** FlutterMapTileCaching (FMTC ObjectBox)
- **Localization:** flutter_localizations (10+ languages)

## Architecture Pattern

Clean Architecture with service layer:

```
lib/
├── models/          # Data models (Dart classes)
├── services/       # Firestore/Backend integration
├── providers/       # State management (Provider)
├── screens/        # UI screens/pages
├── widgets/        # Reusable UI components
├── theme/          # App theming (colors, typography)
├── utils/          # Utilities (validators, codecs)
└── l10n/           # Localization files
```

## Core Features Implemented

### 1. Authentication
- Google Sign-In
- Email/Password registration
- Session persistence (Firestore)
- Multi-tenant (per-company isolation)

### 2. Service Orders (Ordens de Serviço)
- Create OS with client/equipment selection
- Status workflow: Created → Assigned → In Progress → Review → Completed
- PDF report generation
- Quotation/Approval flow
- Event timeline tracking

### 3. Client Management
- CRUD operations
- Equipment association
- Geocoding integration

### 4. Equipment Management
- QR code scanning
- Equipment details/inventory
- Link to service orders

### 5. Checklist System
- Template creation
- Dynamic checklist execution
- Photo evidence capture
- Mandatory photo validation

### 6. Technician Management
- Profile management
- Expert score/rating system
- Performance tracking

### 7. Execution Flow
- Step-by-step execution UI
- Voice input support
- Signature capture
- Photo evidence
- Review/approval workflow

### 8. Notifications
- Local notifications
- Push notifications (Firebase)
- In-app notification center

### 9. Reports
- PDF generation ( quotation reports)
- Execution reports

### 10. Inventory
- Equipment tracking
- Stock management

## Data Models

| Model | Description |
|-------|------------|
| Order | Service order (main entity) |
| UserProfile | User/technician data |
| Technician | Technician details + scores |
| Quotation | Price quotes for OS |
| InventoryItem | Equipment inventory |
| OrderEvent | Timeline events |
| ExecutionModels | Execution step data |

## Firestore Collections

Based on service files, collections include:
- `users`
- `clients`
- `orders`
- `equipment`
- `checklists`
- `checklistTemplates`
- `quotations`
- `technicians`
- `notifications`
- `inventory`

## Security Rules

Client-side company isolation via Firestore Rules:
- Users can only access data from their company

## Key Integrations

- Firebase (Auth, Firestore, Storage, Messaging, Analytics)
- Google Maps/Geocoding
- GoRouter (navigation)
- Provider (state)
- PDF generation (report builder)

## Current State

**Status:** Production-ready Flutter app
**Code Size:** 100+ Dart files
**Localization:** 10+ languages
**Offline Support:** Enabled (Firestore persistence)

---
*Mapped: 2025-05-06 during new-project initialization*