# Phase 7: Route Optimization - Context

**Gathered:** 2026-05-07
**Status:** Ready for planning

<domain>
## Phase Boundary

Sistema de roteirização para técnicos com múltiplas OS. Técnico vê lista de OS no mapa, sistema calcula rota otimizada, técnico pode reordenar manualmente.
</domain>

<decisions>
## Implementation Decisions

### OS Location
- **D-01:** OS location comes from Equipment geolocation (`EquipmentEntity.geolocation`)
- **Rationale:** EquipmentEntity already has Geolocation value object, simplest path

### Route API
- **D-02:** Use OSRM API for route optimization
- **D-03:** Cache calculated routes locally for offline access
- **Rationale:** Free, open source, good accuracy; caching enables offline work

### Map UI
- **D-04:** New dedicated route screen (not integrated into list)
- **D-05:** Full screen map layout (not split view or tabbed)
- **Rationale:** Simpler to implement, dedicated focus on routing

### Ordering
- **D-06:** Manual reorder via drag handles
- **D-07:** Route recalculates automatically when order changes
- **Rationale:** Technician autonomy, intuitive interaction

</decisions>

<canonical_refs>
## Canonical References

### Project
- `.planning/PROJECT.md` — Project context, constraints, tech stack
- `.planning/REQUIREMENTS.md` — v2.0 requirements (ROTA-01 to ROTA-04)
- `.planning/ROADMAP.md` — Phase 7 goal and success criteria

### Codebase
- `frontend/lib/widgets/company_map_widget.dart` — Existing map widget (flutter_map, FMTC)
- `frontend/lib/domain/entities/equipment/equipment_entity.dart` — EquipmentEntity with Geolocation
- `frontend/lib/domain/value_objects/geolocation.dart` — Geolocation value object
- `frontend/lib/data/mappers/equipment_mapper.dart` — Equipment with geolocation mapping

### Prior Phase Context
- `.planning/phases/04-presentation/04-CONTEXT.md` — Provider migration decisions
- `.planning/phases/06-audit-correcao/06-CONTEXT.md` — Audit findings

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `CompanyMapWidget`: flutter_map + FMTC tile caching (reuse for route map)
- `Geolocation` value object: distance calculations already available
- `EquipmentEntity.geolocation`: LatLng available on equipment

### Established Patterns
- `flutter_map` with `FMCTileProvider`: Already used for offline tile caching
- Provider pattern: New route provider should follow existing pattern

### Integration Points
- `OrderEntity` links to `equipmentId`: Equipment geolocation via equipmentId
- `ClientEntity.geolocation`: Fallback if equipment has no location
- `FirestoreEquipmentRepository`: Equipment queries for location data

</code_context>

<specifics>
## Specific Ideas

- Route screen: `/route-screen` or `/technician/route`
- Map markers: OS equipment locations as pins
- Route line: Polyline connecting OS in order
- Reorderable list below map for OS order
- Route recalculation on reorder (calls OSRM again)

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope

</deferred>

---

*Phase: 7-Route Optimization*
*Context gathered: 2026-05-07*
