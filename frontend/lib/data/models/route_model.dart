import 'package:latlong2/latlong.dart';

class RouteModel {
  final String routeId;
  final List<LatLng> geometry;
  final double distanceMeters;
  final double durationSeconds;
  final List<RouteLeg> legs;

  const RouteModel({
    required this.routeId,
    required this.geometry,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.legs,
  });

  factory RouteModel.fromOsrmJson(Map<String, dynamic> json) {
    final routes = json['routes'] as List<dynamic>? ?? [];
    if (routes.isEmpty) {
      throw Exception('No routes found in OSRM response');
    }
    final route = routes.first as Map<String, dynamic>;

    final geometryStr = route['geometry'] as String? ?? '';
    final geometry = _decodePolyline(geometryStr);

    final distance = (route['distance'] as num?)?.toDouble() ?? 0.0;
    final duration = (route['duration'] as num?)?.toDouble() ?? 0.0;

    final legsList = route['legs'] as List<dynamic>? ?? [];
    final legs = legsList
        .asMap()
        .entries
        .map((e) => RouteLeg.fromOsrmJson(e.value as Map<String, dynamic>, e.key))
        .toList();

    return RouteModel(
      routeId: DateTime.now().millisecondsSinceEpoch.toString(),
      geometry: geometry,
      distanceMeters: distance,
      durationSeconds: duration,
      legs: legs,
    );
  }

  static List<LatLng> _decodePolyline(String encoded) {
    final List<LatLng> coordinates = [];
    int index = 0;
    int lat = 0;
    int lng = 0;

    while (index < encoded.length) {
      int shift = 0;
      int result = 0;
      int byte;

      do {
        if (index >= encoded.length) {
          byte = 0;
          break;
        }
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1f) << shift;
        shift += 5;
      } while (byte >= 0x20);

      lat += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);

      shift = 0;
      result = 0;

      do {
        if (index >= encoded.length) {
          byte = 0;
          break;
        }
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1f) << shift;
        shift += 5;
      } while (byte >= 0x20);

      lng += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);

      coordinates.add(LatLng(lat / 1e5, lng / 1e5));
    }

    return coordinates;
  }

  Map<String, dynamic> toJson() => {
        'routeId': routeId,
        'distanceMeters': distanceMeters,
        'durationSeconds': durationSeconds,
        'legs': legs.map((l) => l.toJson()).toList(),
      };
}

class RouteLeg {
  final int index;
  final double distanceMeters;
  final double durationSeconds;
  final String? summary;

  const RouteLeg({
    required this.index,
    required this.distanceMeters,
    required this.durationSeconds,
    this.summary,
  });

  factory RouteLeg.fromOsrmJson(Map<String, dynamic> json, int index) {
    return RouteLeg(
      index: index,
      distanceMeters: (json['distance'] as num?)?.toDouble() ?? 0.0,
      durationSeconds: (json['duration'] as num?)?.toDouble() ?? 0.0,
      summary: json['summary'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'index': index,
        'distanceMeters': distanceMeters,
        'durationSeconds': durationSeconds,
        'summary': summary,
      };
}
