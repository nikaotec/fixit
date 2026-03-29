import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:fixit/services/firestore_helper.dart';
import 'package:fixit/services/firestore_order_service.dart';
import 'package:fixit/models/order_event.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late MockFirebaseAuth mockAuth;
  late MockUser mockUser;

  setUp(() async {
    fakeFirestore = FakeFirebaseFirestore();
    mockUser = MockUser(uid: 'user123');
    mockAuth = MockFirebaseAuth(mockUser: mockUser, signedIn: true);

    FirestoreHelper.initializeForTest(fakeFirestore, mockAuth);
    FirestoreOrderService.initializeForTest(mockAuth);

    // Setup initial data that FirestoreHelper expects
    await fakeFirestore.collection('users').doc('user123').set({
      'companyId': 'company456',
    });
  });

  group('FirestoreOrderService Tests', () {
    test(
      'createOrder saves deep-cloned checklist and creates audit log',
      () async {
        final checklistData = {
          'id': 'chk1',
          'nome': 'Manutenção Padrão',
          'itens': [
            {
              'id': 'item1',
              'descricao': 'Limpar filtros',
              'critico': true,
              'obrigatorioFoto': true,
            },
          ],
        };

        final order = await FirestoreOrderService.create(
          prioridade: 'ALTA',
          orderType: 'PREVENTIVA',
          checklistData: checklistData,
          checklistId: 'chk1',
        );

        // Verify returned order
        expect(order.priority, 'ALTA');
        expect(order.status, 'ABERTA');
        expect(order.checklistInstanciado.length, 1);
        final instanciado = order.checklistInstanciado.first;
        expect(instanciado.descricao, 'Limpar filtros');
        expect(instanciado.completed, false);
        expect(instanciado.obrigatorio, true);
        expect(instanciado.obrigatorioFoto, true);

        // Verify firestore data
        final col = await FirestoreHelper.companyCollection('serviceOrders');
        final doc = await col.doc(order.id).get();
        expect(doc.exists, true);

        final data = doc.data() as Map<String, dynamic>;
        expect(data['checklistInstanciado'][0]['completed'], false);

        // Verify audit log
        final events = await FirestoreOrderService.getEvents(order.id);
        expect(events.length, 1);
        expect(events.first.type, OrderEventType.created);
        expect(events.first.userId, 'user123');
      },
    );

    test('updateStatus saves new status and creates audit log', () async {
      // Arrange - create an order manually
      final col = await FirestoreHelper.companyCollection('serviceOrders');
      final docRef = col.doc('order2');
      await docRef.set({
        'status': 'ABERTA',
        'prioridade': 'MEDIA',
        'tipo': 'CORRETIVA',
        'checklistInstanciado': [],
      });

      // Act
      await FirestoreOrderService.updateStatus(
        id: 'order2',
        status: 'EM_ANDAMENTO',
        previousStatus: 'ABERTA',
      );

      // Assert Order update
      final doc = await docRef.get();
      final data = doc.data() as Map<String, dynamic>;
      expect(data['status'], 'EM_ANDAMENTO');
      expect(data['dataInicioExecucao'], isNotNull);

      // Assert Audit Log
      final events = await FirestoreOrderService.getEvents('order2');
      expect(events.length, 1);
      expect(events.first.type, OrderEventType.statusChanged);
      expect(events.first.payload?['de'], 'ABERTA');
      expect(events.first.payload?['para'], 'EM_ANDAMENTO');
    });

    test('assignTechnician updates fields and creates audit log', () async {
      // Arrange
      final col = await FirestoreHelper.companyCollection('serviceOrders');
      final docRef = col.doc('order3');
      await docRef.set({
        'status': 'ABERTA',
        'prioridade': 'BAIXA',
        'tipo': 'CORRETIVA',
      });

      // Act
      await FirestoreOrderService.assignTechnician(
        orderId: 'order3',
        technicianId: 'tech99',
        technicianName: 'João Silva',
      );

      // Assert
      final doc = await docRef.get();
      final data = doc.data() as Map<String, dynamic>;
      expect(data['responsavelId'], 'tech99');
      expect(data['responsavel']['name'], 'João Silva');
      expect(data['status'], 'ATRIBUIDA');

      // Assert Audit Log
      final events = await FirestoreOrderService.getEvents('order3');
      expect(events.length, 1);
      expect(events.first.type, OrderEventType.technicianAssigned);
      expect(events.first.payload?['tecnicoId'], 'tech99');
    });
  });
}
