# Implementation Plan: User Profile & Gamified Expert System

## Goal
Implement a complete User Profile system with a Cobalt Enterprise theme UI, robust Firestore/Storage syncing, custom role validation, and a gamified "Score de Especialista" (Expert Score) that automatically awards badges based on real-world OS execution.

## User Review Required
> [!IMPORTANT]
> The "Score de Especialista" requires counting completed Service Orders. Doing this purely on the mobile client (running `col.where('status', '==', 'CONCLUIDA').get()`) is possible but less secure against cheating. Ideally, this should be a Firebase Cloud Function.
> 
> **Question:** Can I implement the calculation purely on the Flutter side for now (as a query when loading the profile), or do you want me to write a Cloud Function in the `functions/` directory for true authority? I will assume Flutter-side read-only aggregation for now unless you instruct me to use Node.js Functions.

## Proposed Changes

### 1. Data Model (`frontend/lib/models/user_profile.dart`)
#### [NEW] `frontend/lib/models/user_profile.dart`
- Create `UserProfileModel`.
- Fields: `uid`, `name`, `bio`, `photoUrl`, `specialties` (List<String>), `certifications` (List<String> - URLs), `rating` (double), `subscriptionType` (`FREE`, `PRO`, `BUSINESS`), `customLogoUrl` (optional), `isPublic` (bool).
- Include `toMap` and `fromMap` factory.

### 2. Backend Logic (`frontend/lib/services/firestore_profile_service.dart`)
#### [NEW] `frontend/lib/services/firestore_profile_service.dart`
- **CRUD**: Sync with Firestore `users/{uid}`.
- **Storage Sub-service**: Image compression and upload to Firebase Storage `users/{userId}/certifications/` and `images/logos/`.
- **Claim Validation**: When loading, check `FirebaseAuth.instance.currentUser?.getIdTokenResult()` for Custom Claims (e.g., `role: PRO`) to enable/disable `customLogoUrl` visibility, ensuring a secure "Pulo do Gato".

### 3. "Score de Especialista" Logic (`frontend/lib/services/expert_score_service.dart`)
#### [NEW] `frontend/lib/services/expert_score_service.dart`
- A service that queries the `serviceOrders` collection where `technicianId == uid` and `status == 'CONCLUIDA'`.
- It counts the `tipo` (e.g., HVAC, Electrical) and if the count >= 50, it yields a "Verificado" badge object to the UI dynamically. This is the gamification engine.

### 4. UI Implementation (`frontend/lib/screens/profile/user_profile_screen.dart`)
#### [NEW] `frontend/lib/screens/profile/user_profile_screen.dart`
- **Theme**: Cobalt Enterprise (Primary: `#0047AB`).
- **Header**: Circular Avatar, Name, Subscription Badge.
- **Qualifications**: "Sobre Mim" TextField (with mic icon for Voice-to-Text), Specialties Chips.
- **Certifications**: Horizontal ListView of thumbnails + "+" button.
- **Branding Panel**: Conditional UI. If Free: "Upgrade para Custom Logo". If Pro: Image selector.
- **Metrics Grid**: Simple grid showing "OS Concluídas", "Avaliação Média", "Experiência".
- **Actions**: "Editar Dados", "Gerenciar Assinatura", "Sair".

## Verification Plan

### Automated/Manual Testing
- Run `flutter analyze` ensuring the new models and UI components do not break existing code.
- Verify that conditional rendering (Free vs Pro) works accurately in UI tests by mocking the User Profile.
- The `test-engineer` will review the UI for constraints (e.g., text overflow in the bio or specialties).
