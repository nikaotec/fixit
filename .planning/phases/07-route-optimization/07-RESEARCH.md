# Phase 7: Route Optimization - Research

**Researched:** 2026-05-07
**Status:** Complete

---

## OSRM API Integration

### Route Service

- **API:** OSRM Public API (demo.openstreetmap.de)
- **Endpoint:** `https://router.project-osrm.org/route/v1/driving/{coordinates}`
- **Format:** JSON with geometry (polyline/geojson)
- **Limit:** 5 requests/second (demo), upgrade for production

### Response Schema

```json
{
  "code": "Ok",
  "routes": [
    {
      "geometry": "encoded polyline or geojson",
      "distance": 1234.5,
      "duration": 567.8,
      "legs": [...]
    }
  ]
}
```

### Flutter Integration

- **http** package for API calls
- **latlong2** already imported — use LatLng between points
- **polyline** decoding via `flutter_polyline` or manual decode

---

## Offline Route Caching

### Strategy

1. **Store in FMTC:** Already using flutter_map_tile_caching
2. **Route Store:** Add FMTCObjectBox for route geometry
3. **Sync:** When online, fetch all routes for assigned OS
4. **Fallback:** When offline, serve cached routes

### Implementation

- Route model: `RouteModel { osOrderId, geometry, distance, duration, calculatedAt }`
- Cache TTL: 24 hours (recalculate daily)
- Provider pattern for state management

---

## Map Visualization

### Reusing CompanyMapWidget

- Existing widget uses FlutterMap
- Extend with PolylineLayer for route line
- MarkerLayer already handles equipment pins
- No need to duplicate tile caching setup

### New Dependencies

- `flutter_polyline` — decode OSRM encoded polylines
- No new packages required beyond existing

---

## Implementation Patterns

### RouteProvider

```dart
class RouteProvider extends ChangeNotifier {
  List<ServiceOrderEntity> _orders = [];
  List<LatLng> _routePoints = [];
  bool _loading = false;
  
  // Methods: loadOrders(), calculateRoute(), reorderOrders()
}
```

### RouteRepository

- Interface: `RouteRepository`
- Implementation: `RouteRepositoryImpl` (HTTP + cache)
- Register via get_it

---

## Verification Tests

- Unit test: OSRM response parsing
- Unit test: Route distance calculation
- Widget test: Route screen renders markers
- Integration test: Full route calculation flow

---

**Research complete**