# STATE.md

**Project:** FixIt Flutter App Refactoring
**Current Milestone:** v2.0 (Planning)

---

## Current Position

| Property | Value |
|----------|-------|
| **Phase** | Not started (defining requirements) |
| **Plan** | — |
| **Status** | Defining requirements |
| **Progress** | 0% |
| **Last activity** | 2026-05-07 — Milestone v2.0 started |

---

## Parameters

| Property | Value |
|----------|-------|
| **Platform** | Flutter |
| **Stack** | Firebase, Provider, GoRouter |
| **DI** | get_it |
| **Testing** | mocktail, flutter_test |
| **Granularity** | Compact (2-4 phases) |

---

## Milestone Goals (v2.0)

### Core Features

1. **Rota Otimizada** — Sistema de roteirização para técnicos com múltiplas OS
2. **IA Assistance** — IA para resumir problemas e sugerir soluções
3. **Real-time Tracking** — Cliente acompanha ETA em tempo real

### Actions Required

1. Define requirements for route optimization
2. Define requirements for AI integration
3. Define requirements for real-time tracking
4. Create roadmap

---

## Previous Milestone Context (v1.1)

### Completed Work
- Phase 1-6 completed
- Clean Architecture verified
- 76 tests passing
- Provider → Use Case migration complete

### Validated Capabilities (v1.1)
- OS receive - OrderEntity, create_service_order_screen.dart ✓
- Checklist obrigatório - checklistId, checklistExecution ✓
- Fotos obrigatórias - image_picker, mandatory_photo_widget.dart ✓
- Assinatura digital - signature package ✓
- Geolocalização - geolocator package ✓
- Grava áudio - speech_to_text, SpeechService ✓
- Funciona offline (parcial) - cache de tiles, GeoJSON ✓

### Missing Capabilities (v2.0 focus)
- Route optimization (ROTA-01, ROTA-02)
- AI problem summarization (IA-01)
- AI solution suggestions (IA-02)
- Real-time ETA tracking (TRCK-01, TRCK-02)

---

## Accumulated Context

### Decisions Made (v1.x)

- **DI Choice**: get_it for service locator
- **State Management**: Provider retained
- **Testing**: mocktail over mockito
- **Architecture**: Incremental via strangler fig
- **Failure Pattern**: Either<Failure, T>

### Known Concerns (v2.0)

1. **AI Provider**: Gemini vs OpenAI decision needed
2. **Routing API**: OSRM vs Google Routes decision needed
3. **Real-time Architecture**: WebSocket vs Firestore real-time listeners

### Blockers

None - starting new milestone

---

## Session Continuity

### Planning Session (v2.0)

**When:** 2026-05-07
**What:** Started milestone v2.0 - Route, AI, Tracking
**Result:** Confirmed features: route optimization, AI assistance, real-time tracking

### Next Session

- [ ] Define detailed requirements for v2.0
- [ ] Create roadmap for v2.0 phases
- [ ] Start Phase 1 execution
