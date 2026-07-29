import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:fixit/services/firestore_helper.dart';
import 'package:fixit/services/firestore_order_service.dart';
import 'package:fixit/models/order.dart';
import 'package:fixit/models/order_event.dart';
import 'package:fixit/services/firestore_notification_service.dart';
import 'package:fixit/services/firestore_technician_service.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late MockFirebaseAuth mockAuth;
  late MockUser mockUser;

  setUp(() async {
    fakeFirestore = FakeFirebaseFirestore();
    mockUser = MockUser(uid: 'user123');
    mockAuth = MockFirebaseAuth(mockUser: mockUser, signedIn: true);

    FirestoreHelper.initializeForTest(fakeFirestore, mockAuth);
    FirestoreOrderService.initializeForTest(mockAuth, fakeFirestore);
    FirestoreTechnicianService.initializeForTest(fakeFirestore);
    FirestoreNotificationService.initializeForTest(mockAuth, fakeFirestore);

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

    test('acceptOrder updates acceptanceStatus, status, and creates audit log', () async {
      // Arrange
      final col = await FirestoreHelper.companyCollection('serviceOrders');
      final docRef = col.doc('orderAccept');
      await docRef.set({
        'status': 'PENDENTE_ACEITACAO',
        'acceptanceStatus': 'PENDENTE',
        'responsavelId': 'techB',
        'responsavel': {'id': 'techB', 'name': 'Técnico B'},
      });

      // Act
      await FirestoreOrderService.acceptOrder(
        orderId: 'orderAccept',
        technicianId: 'techB',
      );

      // Assert
      final doc = await docRef.get();
      final data = doc.data() as Map<String, dynamic>;
      expect(data['acceptanceStatus'], 'ACEITO');
      expect(data['status'], 'ATRIBUIDA');

      // Assert Audit Log
      final events = await FirestoreOrderService.getEvents('orderAccept');
      expect(events.length, 1);
      expect(events.first.payload?['para'], 'ACEITO');
    });

    test('declineOrder updates status to ABERTA, stores recusalReason, and creates audit log', () async {
      // Arrange
      final col = await FirestoreHelper.companyCollection('serviceOrders');
      final docRef = col.doc('orderDecline');
      await docRef.set({
        'status': 'PENDENTE_ACEITACAO',
        'acceptanceStatus': 'PENDENTE',
        'responsavelId': 'techB',
        'responsavel': {'id': 'techB', 'name': 'Técnico B'},
      });

      // Act
      await FirestoreOrderService.declineOrder(
        orderId: 'orderDecline',
        technicianId: 'techB',
        reason: 'Veículo em manutenção',
      );

      // Assert
      final doc = await docRef.get();
      final data = doc.data() as Map<String, dynamic>;
      expect(data['acceptanceStatus'], 'RECUSADO');
      expect(data['status'], 'ABERTA');
      expect(data.containsKey('responsavelId'), false);
      expect(data['recusalReason'], 'Veículo em manutenção');

      // Assert Audit Log
      final events = await FirestoreOrderService.getEvents('orderDecline');
      expect(events.length, 1);
      expect(events.first.payload?['para'], 'ABERTA');
      expect(events.first.payload?['motivo'], 'Veículo em manutenção');
    });

    test('streamById emits real-time updates when order is modified by another technician', () async {
      // Arrange
      final col = await FirestoreHelper.companyCollection('serviceOrders');
      final docRef = col.doc('orderRealtime');
      await docRef.set({
        'status': 'PENDENTE_ACEITACAO',
        'prioridade': 'ALTA',
        'tipo': 'CORRETIVA',
        'responsavelId': 'techB',
        'responsavel': {'id': 'techB', 'name': 'Técnico B'},
      });

      final emittedOrders = <Order?>[];
      final sub = FirestoreOrderService.streamById('orderRealtime').listen((o) {
        emittedOrders.add(o);
      });

      await Future.delayed(Duration.zero);

      // Simulate Technician B Accepting
      await docRef.update({
        'status': 'ATRIBUIDA',
        'acceptanceStatus': 'ACEITO',
      });
      await Future.delayed(Duration.zero);

      // Simulate Technician B Starting Execution
      await docRef.update({
        'status': 'EM_ANDAMENTO',
      });
      await Future.delayed(Duration.zero);

      await sub.cancel();

      expect(emittedOrders.length, 3);
      expect(emittedOrders[0]?.status, 'PENDENTE_ACEITACAO');
      expect(emittedOrders[1]?.status, 'ATRIBUIDA');
      expect(emittedOrders[1]?.acceptanceStatus, 'ACEITO');
      expect(emittedOrders[2]?.status, 'EM_ANDAMENTO');
    });

    test('cross-company assignment creates reference in assignedOrders and accepts correctly', () async {
      final order = await FirestoreOrderService.create(
        prioridade: 'ALTA',
        orderType: 'CORRETIVA',
        responsavelId: 'techExternal',
        responsavelData: {'id': 'techExternal', 'name': 'Técnico Externo'},
      );

      final refDoc = await fakeFirestore
          .collection('users')
          .doc('techExternal')
          .collection('assignedOrders')
          .doc(order.id)
          .get();

      expect(refDoc.exists, true);
      expect(refDoc.data()?['sourceCompanyId'], 'company456');

      await FirestoreOrderService.acceptOrder(
        orderId: order.id,
        technicianId: 'techExternal',
        sourceCompanyId: 'company456',
      );

      final updatedDoc = await fakeFirestore
          .collection('companies')
          .doc('company456')
          .collection('serviceOrders')
          .doc(order.id)
          .get();

      expect(updatedDoc.data()?['status'], 'ATRIBUIDA');
      expect(updatedDoc.data()?['acceptanceStatus'], 'ACEITO');
    });
  });
}
