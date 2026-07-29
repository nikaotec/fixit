import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fixit/presentation/widgets/order_route_card.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/value_objects/order_id.dart';
import 'package:fixit/domain/value_objects/order_status.dart';
import 'package:fixit/theme/app_colors.dart';

void main() {
  group('OrderRouteCard', () {
    Widget buildWidget({
      required OrderEntity order,
      int index = 0,
      VoidCallback? onTap,
      VoidCallback? onStart,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: ReorderableListView(
            onReorder: (_, __) {},
            children: [
              OrderRouteCard(
                key: ValueKey(order.id.value),
                order: order,
                index: index,
                onTap: onTap,
                onStart: onStart,
              ),
            ],
          ),
        ),
      );
    }

    OrderEntity createOrder({
      OrderStatus status = OrderStatus.atribuida,
      String? equipmentBrand = 'Ar Condicionado Split',
      String? problemDescription = 'Não gela corretamente',
    }) {
      return OrderEntity(
        id: OrderId('OS-TEST-001'),
        status: status,
        priority: Priority.alta,
        orderType: OrderType.manutencao,
        equipmentBrand: equipmentBrand,
        problemDescription: problemDescription,
      );
    }

    testWidgets('displays order number based on index', (tester) async {
      await tester.pumpWidget(buildWidget(
        order: createOrder(),
        index: 0,
      ));

      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('displays equipment brand', (tester) async {
      await tester.pumpWidget(buildWidget(
        order: createOrder(equipmentBrand: 'Geladeira Brastemp'),
      ));

      expect(find.text('Geladeira Brastemp'), findsOneWidget);
    });

    testWidgets('displays problem description', (tester) async {
      await tester.pumpWidget(buildWidget(
        order: createOrder(problemDescription: 'Motor fazendo ruido'),
      ));

      expect(find.text('Motor fazendo ruido'), findsOneWidget);
    });

    testWidgets('displays drag handle icon', (tester) async {
      await tester.pumpWidget(buildWidget(order: createOrder()));

      expect(find.byIcon(Icons.drag_handle), findsOneWidget);
    });

    testWidgets('calls onTap when card is tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(buildWidget(
        order: createOrder(),
        onTap: () => tapped = true,
      ));

      await tester.tap(find.byType(InkWell).first);
      expect(tapped, isTrue);
    });

    testWidgets('shows Iniciar button for atribuida status', (tester) async {
      await tester.pumpWidget(buildWidget(
        order: createOrder(status: OrderStatus.atribuida),
        onStart: () {},
      ));

      expect(find.text('Iniciar'), findsOneWidget);
    });

    testWidgets('does not show Iniciar button for emAndamento status', (tester) async {
      await tester.pumpWidget(buildWidget(
        order: createOrder(status: OrderStatus.emAndamento),
      ));

      expect(find.text('Iniciar'), findsNothing);
    });

    testWidgets('calls onStart when Iniciar is pressed', (tester) async {
      var started = false;
      await tester.pumpWidget(buildWidget(
        order: createOrder(),
        onStart: () => started = true,
      ));

      await tester.tap(find.text('Iniciar'));
      expect(started, isTrue);
    });

    testWidgets('displays schedule icon', (tester) async {
      await tester.pumpWidget(buildWidget(order: createOrder()));

      expect(find.byIcon(Icons.schedule), findsOneWidget);
    });

    testWidgets('displays build icon for orderType', (tester) async {
      await tester.pumpWidget(buildWidget(order: createOrder()));

      expect(find.byIcon(Icons.build), findsOneWidget);
    });

    testWidgets('displays order type displayName', (tester) async {
      await tester.pumpWidget(buildWidget(
        order: createOrder(),
      ));

      expect(find.text('Manutenção'), findsOneWidget);
    });

    testWidgets('renders with different status colors', (tester) async {
      for (final status in OrderStatus.values) {
        await tester.pumpWidget(buildWidget(
          order: createOrder(status: status),
        ));

        expect(find.byType(OrderRouteCard), findsOneWidget);
      }
    });

    testWidgets('has ReorderableDragStartListener for reordering', (tester) async {
      await tester.pumpWidget(buildWidget(order: createOrder()));

      expect(find.byType(ReorderableDragStartListener), findsOneWidget);
    });
  });
}