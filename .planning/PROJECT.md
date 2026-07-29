# PROJECT.md

**Project Name:** FixIt - Sistema de Ordem de Serviço
**Domain:** Flutter Mobile Application (Service Order Management)
**Refactoring Type:** Architecture Modernization → Feature Enhancement

---

## Current Milestone: v2.0 (Complete)

**Goal:** Add missing features: route optimization, AI assistance, real-time tracking

**Target features:**
- ✅ Rota otimizada para técnicos (ROTA-01 a ROTA-04)
- ✅ IA para resumir problemas e sugerir soluções (IA-01 a IA-03)
- ✅ Cliente acompanha ETA em tempo real (TRCK-01 a TRCK-04)

---

## Previous Milestone: v1.1 Consolidação da Refatoração ✓ SHIPPED 2026-05-06

**Shipped:**
1. ✓ Provider migration complete - OrderProvider e ClientProvider usam Use Cases
2. ✓ 76 tests passing
3. ✓ ROADMAP/STATE inconsistency fixed
4. ✓ Clean Architecture verified across all layers

**Technical Debt:**
- test_utils.dart não foi criado (baixo impacto)

---

## What This Is

Flutter/Firebase mobile app for field service companies. Technicians receive service orders (OS), execute them with checklists/photos/signature, and clients track progress. Current app has OS management, checklists, photos, signature, geolocation, audio dictation, and offline map caching — but lacks route optimization, AI assistance, and real-time ETA tracking.

## Core Value

Field technicians complete service orders efficiently with minimal administrative overhead. Clients trust the service because they can track progress in real-time.

## Requirements

### Validated (v1.1)

- ✓ DI com get_it - v1.0/v1.1
- ✓ Either<Failure, T> pattern - v1.0/v1.1
- ✓ Clean Architecture layers - v1.0/v1.1
- ✓ Provider → Use Case migration - v1.1
- ✓ 76 unit tests - v1.1
- ✓ OS receive - OrderEntity, create_service_order_screen.dart
- ✓ Checklist obrigatório - checklistId, checklistExecution
- ✓ Fotos obrigatórias - image_picker, mandatory_photo_widget.dart
- ✓ Assinatura digital - signature package
- ✓ Geolocalização - geolocator package
- ✓ Grava áudio - speech_to_text, SpeechService
- ✓ Funciona offline (parcial) - cache de tiles, GeoJSON

### Active (v2.0)

- [x] **ROTA-01**: Sistema de roteirização para técnicos com múltiplas OS - v2.0
- [x] **ROTA-02**: Otimização de rota baseada em localização - v2.0
- [x] **IA-01**: IA resume problema do cliente a partir de texto/áudio - v2.0
- [x] **IA-02**: IA sugere soluções baseada no histórico - v2.0
- [x] **IA-03**: Técnico pode rejeitar ou editar sugestões - v2.0
- [x] **TRCK-01**: Cliente acompanha ETA em tempo real - v2.0
- [x] **TRCK-02**: Atualização de status via push notification - v2.0

### Out of Scope

- New features (except the 6 above) - deferred to v3+
- UI/UX changes - design system out of scope
- Backend refactoring - Firebase functions untouched
- Cross-platform expansion

## Context

**Current capabilities (v1.1):**
- Create/receive service orders (OS)
- Mandatory checklists with photo capture
- Digital signature capture
- Geolocation capture
- Voice dictation for observations
- Partial offline support (map tiles cached via FMTC)

**Missing capabilities (v2.0 focus):**
- Route optimization for multi-OS routes
- AI-powered problem summarization
- AI-powered solution suggestions
- Real-time ETA tracking for clients

## Constraints

- **No big-bang migration**: Incremental strangler fig pattern
- **Maintain feature parity**: Existing functionality preserved
- **Minimal downtime**: Working app at each phase end
- **Backward compatible**: New features optional during transition
- **Firebase backend**: Functions for ETA updates and route calculations
- **AI Provider**: Gemini API for Flutter (google_gemini or similar)

## Technology Stack

| Category | Technology |
|----------|------------|
| Framework | Flutter 3.x |
| DI | get_it ^8.x |
| State | Provider ^6.x |
| Firestore | cloud_firestore ^5.x |
| AI | Gemini for Flutter |
| Routing | OSRM or Google Routes API |
| Maps | flutter_map + latlong2 |

## Key Decisions

| Decision | Rationale | Status |
|----------|-----------|--------|
| get_it over injectable | Lower migration cost | ✓ Good |
| Provider retained | Minimal migration needed | ✓ Good |
| mocktail over mockito | No code generation | ✓ Good |
| Incremental strangler fig | No big-bang | ✓ Good |
| Gemini over OpenAI | Native Flutter package available | — Pending |
| OSRM over Google Routes | Open source, no API cost | — Pending |

---

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd-transition`):
1. Requirements invalidated? → Move to Out of Scope with reason
2. Requirements validated? → Move to Validated with phase reference
3. New requirements emerged? → Add to Active
4. Decisions to log? → Add to Key Decisions
5. "What This Is" still accurate? → Update if drifted

**After each milestone** (via `/gsd-complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state

---

*Last updated: 2026-05-07 after v2.0 milestone started*
