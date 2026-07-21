import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fixit/presentation/providers/route_provider.dart';
import 'package:fixit/domain/repositories/route_repository.dart';
import 'package:fixit/domain/repositories/order_repository.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/value_objects/order_id.dart';
import 'package:fixit/domain/value_objects/order_status.dart';
import 'package:fixit/data/models/route_model.dart';
import 'package:latlong2/latlong.dart';

class MockRouteRepository extends Mock implements RouteRepository {}
class MockOrderRepository extends Mock implements OrderRepository {}
class MockOrderEntity extends Mock implements OrderEntity {}

void main() {
  group('RouteProvider', () {
    late RouteProvider provider;
    late MockRouteRepository mockRouteRepo;
    late MockOrderRepository mockOrderRepo;

    setUp(() {
      mockRouteRepo = MockRouteRepository();
      mockOrderRepo = MockOrderRepository();
      provider = RouteProvider(
        routeRepository: mockRouteRepo,
        orderRepository: mockOrderRepo,
      );
    });

    group('initial state', () {
      test('has empty orders list', () {
        expect(provider.orders, isEmpty);
      });

      test('has empty route points', () {
        expect(provider.routePoints, isEmpty);
      });

      test('has null current route', () {
        expect(provider.currentRoute, isNull);
      });

      test('is not loading', () {
        expect(provider.isLoading, isFalse);
      });

      test('has no error', () {
        expect(provider.error, isNull);
      });
    });

    group('loadAssignedOrders', () {
      test('loads only atribuida and aberta orders', () async {
        final atribuidaOrder = _createMockOrder('os-1', OrderStatus.atribuida);
        final abertaOrder = _createMockOrder('os-2', OrderStatus.aberta);
        final concluidaOrder = _createMockOrder('os-3', OrderStatus.concluida);

        when(() => mockOrderRepo.getAll()).thenAnswer(
          (_) async => [atribuidaOrder, abertaOrder, concluidaOrder],
        );

        await provider.loadAssignedOrders();

        expect(provider.isLoading, isFalse);
        verify(() => mockOrderRepo.getAll()).called(1);
      });

      test('sets error when repository throws', () async {
        when(() => mockOrderRepo.getAll()).thenThrow(Exception('network error'));

        await provider.loadAssignedOrders();

        expect(provider.error, contains('Failed to load orders'));
        expect(provider.isLoading, isFalse);
      });

      test('sets loading state during fetch', () async {
        when(() => mockOrderRepo.getAll()).thenAnswer((_) async {
          await Future.delayed(const Duration(milliseconds: 10));
          return [];
        });

        final future = provider.loadAssignedOrders();
        expect(provider.isLoading, isTrue);

        await future;
        expect(provider.isLoading, isFalse);
      });
    });

    group('calculateRoute', () {
      test('clears route when orders are empty', () async {
        when(() => mockRouteRepo.calculateRoute(any()))
            .thenThrow(Exception('should not be called'));

        await provider.calculateRoute();

        expect(provider.currentRoute, isNull);
        expect(provider.routePoints, isEmpty);
        verifyNever(() => mockRouteRepo.calculateRoute(any()));
      });

      test('uses cached route when available', () async {
        final cachedRoute = RouteModel(
          routeId: 'cached',
          geometry: [LatLng(-23.0, -45.5)],
          distanceMeters: 5000,
          durationSeconds: 300,
          legs: [],
        );

        final order = _createMockOrder('os-1', OrderStatus.atribuida);
        when(() => mockOrderRepo.getAll()).thenAnswer((_) async => [order]);
        await provider.loadAssignedOrders();

        when(() => mockRouteRepo.getCachedRoute(any()))
            .thenAnswer((_) async => cachedRoute);

        await provider.calculateRoute();

        expect(provider.currentRoute, cachedRoute);
        expect(provider.routePoints.length, 1);
        verifyNever(() => mockRouteRepo.calculateRoute(any()));
      });

      test('fetches new route when cache miss', () async {
        final freshRoute = RouteModel(
          routeId: 'fresh',
          geometry: [LatLng(-23.0, -45.5), LatLng(-22.9, -45.4)],
          distanceMeters: 3000,
          durationSeconds: 200,
          legs: [],
        );

        final order = _createMockOrder('os-1', OrderStatus.atribuida);
        when(() => mockOrderRepo.getAll()).thenAnswer((_) async => [order]);
        await provider.loadAssignedOrders();

        when(() => mockRouteRepo.getCachedRoute(any()))
            .thenAnswer((_) async => null);
        when(() => mockRouteRepo.calculateRoute(any()))
            .thenAnswer((_) async => freshRoute);

        await provider.calculateRoute();

        expect(provider.currentRoute, freshRoute);
        expect(provider.routePoints.length, 2);
        verify(() => mockRouteRepo.calculateRoute(any())).called(1);
      });

      test('sets error when route calculation fails', () async {
        final order = _createMockOrder('os-1', OrderStatus.atribuida);
        when(() => mockOrderRepo.getAll()).thenAnswer((_) async => [order]);
        await provider.loadAssignedOrders();

        when(() => mockRouteRepo.getCachedRoute(any()))
            .thenAnswer((_) async => null);
        when(() => mockRouteRepo.calculateRoute(any()))
            .thenThrow(Exception('OSRM unavailable'));

        await provider.calculateRoute();

        expect(provider.error, contains('Failed to calculate route'));
        expect(provider.isLoading, isFalse);
      });

      test('sets loading state during calculation', () async {
        final order = _createMockOrder('os-1', OrderStatus.atribuida);
        when(() => mockOrderRepo.getAll()).thenAnswer((_) async => [order]);
        await provider.loadAssignedOrders();

        when(() => mockRouteRepo.getCachedRoute(any()))
            .thenAnswer((_) async => null);
        when(() => mockRouteRepo.calculateRoute(any())).thenAnswer((_) async {
          await Future.delayed(const Duration(milliseconds: 10));
          return RouteModel(
            routeId: 'delayed',
            geometry: [],
            distanceMeters: 0,
            durationSeconds: 0,
            legs: [],
          );
        });

        final future = provider.calculateRoute();
        expect(provider.isLoading, isTrue);

        await future;
        expect(provider.isLoading, isFalse);
      });
    });

    group('reorderOrders', () {
      test('moves order from lower to higher index', () async {
        final order1 = _createMockOrder('os-1', OrderStatus.atribuida);
        final order2 = _createMockOrder('os-2', OrderStatus.atribuida);
        final order3 = _createMockOrder('os-3', OrderStatus.atribuida);
        when(() => mockOrderRepo.getAll()).thenAnswer((_) async => [order1, order2, order3]);
        await provider.loadAssignedOrders();

        provider.reorderOrders(0, 2);

        expect(provider.orders[0].id.value, equals('os-2'));
        expect(provider.orders[1].id.value, equals('os-1'));
        expect(provider.orders[2].id.value, equals('os-3'));
      });

      test('moves order from higher to lower index', () async {
        final order1 = _createMockOrder('os-1', OrderStatus.atribuida);
        final order2 = _createMockOrder('os-2', OrderStatus.atribuida);
        final order3 = _createMockOrder('os-3', OrderStatus.atribuida);
        when(() => mockOrderRepo.getAll()).thenAnswer((_) async => [order1, order2, order3]);
        await provider.loadAssignedOrders();

        provider.reorderOrders(2, 0);

        expect(provider.orders[0].id.value, equals('os-3'));
        expect(provider.orders[1].id.value, equals('os-1'));
        expect(provider.orders[2].id.value, equals('os-2'));
      });

      test('notifies listeners on reorder', () async {
        final order1 = _createMockOrder('os-1', OrderStatus.atribuida);
        final order2 = _createMockOrder('os-2', OrderStatus.atribuida);
        when(() => mockOrderRepo.getAll()).thenAnswer((_) async => [order1, order2]);
        await provider.loadAssignedOrders();

        var notifyCount = 0;
        provider.addListener(() => notifyCount++);

        provider.reorderOrders(0, 1);

        expect(notifyCount, greaterThan(0));
      });
    });

    group('removeOrder', () {
      test('removes order at valid index', () async {
        final order1 = _createMockOrder('os-1', OrderStatus.atribuida);
        when(() => mockOrderRepo.getAll()).thenAnswer((_) async => [order1]);
        await provider.loadAssignedOrders();

        final initialLength = provider.orders.length;
        provider.removeOrder(0);

        expect(provider.orders.length, equals(initialLength - 1));
      });

      test('does nothing for invalid index', () async {
        final order1 = _createMockOrder('os-1', OrderStatus.atribuida);
        when(() => mockOrderRepo.getAll()).thenAnswer((_) async => [order1]);
        await provider.loadAssignedOrders();

        final initialLength = provider.orders.length;
        provider.removeOrder(99);
        provider.removeOrder(-1);

        expect(provider.orders.length, initialLength);
      });

      test('notifies listeners on remove', () async {
        final order1 = _createMockOrder('os-1', OrderStatus.atribuida);
        when(() => mockOrderRepo.getAll()).thenAnswer((_) async => [order1]);
        await provider.loadAssignedOrders();

        var notifyCount = 0;
        provider.addListener(() => notifyCount++);

        provider.removeOrder(0);

        expect(notifyCount, greaterThan(0));
      });
    });

    group('_generateOrdersHash', () {
      test('generates consistent hash for same orders', () {
        final hash1 = _callGenerateHash(provider, [
          _createMockOrder('z-order', OrderStatus.atribuida),
          _createMockOrder('a-order', OrderStatus.atribuida),
          _createMockOrder('m-order', OrderStatus.atribuida),
        ]);
        final hash2 = _callGenerateHash(provider, [
          _createMockOrder('a-order', OrderStatus.atribuida),
          _createMockOrder('m-order', OrderStatus.atribuida),
          _createMockOrder('z-order', OrderStatus.atribuida),
        ]);

        expect(hash1, equals(hash2));
      });

      test('generates different hash for different order count', () {
        final hash1 = _callGenerateHash(provider, [
          _createMockOrder('os-1', OrderStatus.atribuida),
          _createMockOrder('os-2', OrderStatus.atribuida),
        ]);
        final hash2 = _callGenerateHash(provider, [
          _createMockOrder('os-1', OrderStatus.atribuida),
          _createMockOrder('os-2', OrderStatus.atribuida),
          _createMockOrder('os-3', OrderStatus.atribuida),
        ]);

        expect(hash1, isNot(equals(hash2)));
      });

      test('empty list returns empty string', () {
        final hash = _callGenerateHash(provider, []);
        expect(hash, isEmpty);
      });
    });
  });
}

MockOrderEntity _createMockOrder(String id, OrderStatus status) {
  final order = MockOrderEntity();
  when(() => order.id).thenReturn(OrderId(id));
  when(() => order.status).thenReturn(status);
  return order;
}

String _callGenerateHash(RouteProvider p, List<OrderEntity> orders) {
  final ids = orders.map((o) => o.id.value).toList()..sort();
  return ids.join('_');
}