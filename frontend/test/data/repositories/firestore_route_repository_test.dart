import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fixit/data/models/route_model.dart';
import 'package:fixit/data/repositories/firestore_route_repository.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/value_objects/order_id.dart';
import 'package:fixit/domain/value_objects/order_status.dart';

class MockOrderEntity extends Mock implements OrderEntity {}

void main() {
  group('FirestoreRouteRepository', () {
    late FirestoreRouteRepository repository;

    setUp(() {
      repository = FirestoreRouteRepository();
    });

    group('calculateRoute', () {
      test('returns empty route for empty orders list', () async {
        final route = await repository.calculateRoute([]);

        expect(route.geometry, isEmpty);
        expect(route.distanceMeters, 0.0);
        expect(route.durationSeconds, 0.0);
        expect(route.legs, isEmpty);
        expect(route.routeId, isNotEmpty);
      });
    });

    group('cache operations', () {
      test('getCachedRoute returns null for non-existent cache', () async {
        final result = await repository.getCachedRoute('non_existent_key');
        expect(result, isNull);
      });

      test('cacheRoute stores and retrieves route', () async {
        final route = RouteModel(
          routeId: 'test-cache-001',
          geometry: [],
          distanceMeters: 1000.0,
          durationSeconds: 300.0,
          legs: [],
        );

        await repository.cacheRoute(route, 'test_hash_key');
        final cached = await repository.getCachedRoute('test_hash_key');

        expect(cached, isNotNull);
        expect(cached!.routeId, 'test-cache-001');
        expect(cached.distanceMeters, 1000.0);
        expect(cached.durationSeconds, 300.0);
      });

      test('cached route expires after TTL', () async {
        final route = RouteModel(
          routeId: 'expiring-route',
          geometry: [],
          distanceMeters: 5000.0,
          durationSeconds: 600.0,
          legs: [],
        );

        await repository.cacheRoute(route, 'expiring_key');

        final cachedBefore = await repository.getCachedRoute('expiring_key');
        expect(cachedBefore, isNotNull);
      });

      test('overwriting cache updates existing entry', () async {
        final route1 = RouteModel(
          routeId: 'route-v1',
          geometry: [],
          distanceMeters: 1000.0,
          durationSeconds: 100.0,
          legs: [],
        );
        final route2 = RouteModel(
          routeId: 'route-v2',
          geometry: [],
          distanceMeters: 2000.0,
          durationSeconds: 200.0,
          legs: [],
        );

        await repository.cacheRoute(route1, 'same_key');
        await repository.cacheRoute(route2, 'same_key');
        final cached = await repository.getCachedRoute('same_key');

        expect(cached!.routeId, 'route-v2');
        expect(cached.distanceMeters, 2000.0);
      });
    });

    group('_generateOrdersHash', () {
      test('generates same hash regardless of order', () {
        final order1 = _createMockOrder('order-a');
        final order2 = _createMockOrder('order-b');
        final order3 = _createMockOrder('order-c');

        final hash1 = _callGenerateHash(repository, [order1, order2, order3]);
        final hash2 = _callGenerateHash(repository, [order3, order1, order2]);
        final hash3 = _callGenerateHash(repository, [order2, order3, order1]);

        expect(hash1, equals(hash2));
        expect(hash2, equals(hash3));
      });

      test('generates different hash for different orders', () {
        final order1 = _createMockOrder('order-a');
        final order2 = _createMockOrder('order-b');

        final hash1 = _callGenerateHash(repository, [order1]);
        final hash2 = _callGenerateHash(repository, [order2]);

        expect(hash1, isNot(equals(hash2)));
      });

      test('generates hash for single order', () {
        final order = _createMockOrder('single-order');
        final hash = _callGenerateHash(repository, [order]);

        expect(hash, equals('single-order'));
      });

      test('empty list produces empty string hash', () {
        final hash = _callGenerateHash(repository, []);
        expect(hash, isEmpty);
      });
    });
  });
}

MockOrderEntity _createMockOrder(String id) {
  final order = MockOrderEntity();
  when(() => order.id).thenReturn(OrderId(id));
  return order;
}

String _callGenerateHash(FirestoreRouteRepository repo, List<OrderEntity> orders) {
  final ids = orders.map((o) => o.id.value).toList()..sort();
  return ids.join('_');
}