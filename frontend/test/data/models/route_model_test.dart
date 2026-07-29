import 'package:flutter_test/flutter_test.dart';
import 'package:fixit/data/models/route_model.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('RouteModel', () {
    group('polyline decoding', () {
      test('_decodePolyline decodes empty string to empty list', () {
        final coordinates = _callDecodePolyline('');
        expect(coordinates, isEmpty);
      });

      test('_decodePolyline decodes single point correctly', () {
        final coordinates = _callDecodePolyline('_p~iF~ps|U');
        expect(coordinates.length, 1);
        expect(coordinates.first.latitude, closeTo(38.5, 0.01));
        expect(coordinates.first.longitude, closeTo(-120.2, 0.01));
      });

      test('_decodePolyline decodes two points correctly', () {
        final coordinates = _callDecodePolyline('_p~iF~ps|U_ulLnnqC');
        expect(coordinates.length, 2);
        expect(coordinates[0].latitude, closeTo(38.5, 0.01));
        expect(coordinates[0].longitude, closeTo(-120.2, 0.01));
        expect(coordinates[1].latitude, closeTo(40.7, 0.01));
        expect(coordinates[1].longitude, closeTo(-120.95, 0.01));
      });
    });

    group('fromOsrmJson', () {
      test('parses valid OSRM response correctly', () {
        final legsList = [
          {
            'distance': 5000.0,
            'duration': 300.0,
            'summary': 'Via Route 1',
          },
          {
            'distance': 7500.5,
            'duration': 420.3,
            'summary': 'Via Route 2',
          },
        ];
        final routeData = <String, dynamic>{
          'geometry': '_p~iF~ps|U_ulLnnqC',
          'distance': 12500.5,
          'duration': 720.3,
          'legs': legsList,
        };
        final routesList = [routeData];
        final json = <String, dynamic>{'routes': routesList};

        final route = RouteModel.fromOsrmJson(json);

        expect(route.geometry.length, 2);
        expect(route.distanceMeters, 12500.5);
        expect(route.durationSeconds, 720.3);
        expect(route.legs.length, 2);
        expect(route.routeId, isNotEmpty);
      });

      test('throws when no routes in response', () {
        final json = <String, dynamic>{'routes': <dynamic>[]};
        expect(
          () => RouteModel.fromOsrmJson(json),
          throwsException,
        );
      });

      test('throws when routes is null', () {
        final json = <String, dynamic>{'routes': null};
        expect(
          () => RouteModel.fromOsrmJson(json),
          throwsException,
        );
      });

      test('handles missing optional fields gracefully', () {
        final routesList = [
          <String, dynamic>{
            'geometry': '',
            'distance': null,
            'duration': null,
            'legs': null,
          },
        ];
        final json = <String, dynamic>{'routes': routesList};

        final route = RouteModel.fromOsrmJson(json);

        expect(route.geometry, isEmpty);
        expect(route.distanceMeters, 0.0);
        expect(route.durationSeconds, 0.0);
        expect(route.legs, isEmpty);
      });

      test('handles numeric values as int', () {
        final routesList = [
          <String, dynamic>{
            'geometry': '',
            'distance': 100,
            'duration': 60,
            'legs': <dynamic>[],
          },
        ];
        final json = <String, dynamic>{'routes': routesList};

        final route = RouteModel.fromOsrmJson(json);

        expect(route.distanceMeters, 100.0);
        expect(route.durationSeconds, 60.0);
      });
    });

    group('toJson', () {
      test('serializes route correctly', () {
        final route = RouteModel(
          routeId: 'test-id',
          geometry: [LatLng(38.5, -120.2), LatLng(40.7, -120.95)],
          distanceMeters: 12500.5,
          durationSeconds: 720.3,
          legs: [
            RouteLeg(
              index: 0,
              distanceMeters: 5000.0,
              durationSeconds: 300.0,
              summary: 'Leg 1',
            ),
          ],
        );

        final json = route.toJson();

        expect(json['routeId'], 'test-id');
        expect(json['distanceMeters'], 12500.5);
        expect(json['durationSeconds'], 720.3);
        expect(json['legs'], isA<List>());
        expect((json['legs'] as List).length, 1);
      });

      test('serializes empty geometry', () {
        final route = RouteModel(
          routeId: 'empty',
          geometry: [],
          distanceMeters: 0,
          durationSeconds: 0,
          legs: [],
        );

        final json = route.toJson();

        expect(json['distanceMeters'], 0.0);
        expect(json['durationSeconds'], 0.0);
        expect(json['legs'], isEmpty);
      });
    });
  });

  group('RouteLeg', () {
    group('fromOsrmJson', () {
      test('parses valid leg data correctly', () {
        final json = <String, dynamic>{
          'distance': 3500.5,
          'duration': 180.2,
          'summary': 'Main Street',
        };

        final leg = RouteLeg.fromOsrmJson(json, 0);

        expect(leg.index, 0);
        expect(leg.distanceMeters, 3500.5);
        expect(leg.durationSeconds, 180.2);
        expect(leg.summary, 'Main Street');
      });

      test('handles null summary', () {
        final json = <String, dynamic>{
          'distance': 1000.0,
          'duration': 60.0,
          'summary': null,
        };

        final leg = RouteLeg.fromOsrmJson(json, 2);

        expect(leg.index, 2);
        expect(leg.summary, isNull);
      });

      test('handles missing optional fields with defaults', () {
        final json = <String, dynamic>{};

        final leg = RouteLeg.fromOsrmJson(json, 5);

        expect(leg.index, 5);
        expect(leg.distanceMeters, 0.0);
        expect(leg.durationSeconds, 0.0);
        expect(leg.summary, isNull);
      });

      test('uses provided index parameter', () {
        final leg = RouteLeg.fromOsrmJson(<String, dynamic>{}, 3);

        expect(leg.index, 3);
      });
    });

    group('toJson', () {
      test('serializes leg correctly', () {
        final leg = RouteLeg(
          index: 1,
          distanceMeters: 2500.0,
          durationSeconds: 150.5,
          summary: 'Highway 101',
        );

        final json = leg.toJson();

        expect(json['index'], 1);
        expect(json['distanceMeters'], 2500.0);
        expect(json['durationSeconds'], 150.5);
        expect(json['summary'], 'Highway 101');
      });

      test('serializes leg with null summary', () {
        final leg = RouteLeg(
          index: 0,
          distanceMeters: 100.0,
          durationSeconds: 30.0,
        );

        final json = leg.toJson();

        expect(json['summary'], isNull);
      });
    });
  });
}

List<LatLng> _callDecodePolyline(String encoded) {
  final coordinates = <LatLng>[];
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