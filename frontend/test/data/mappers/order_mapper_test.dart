import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fixit/data/mappers/order_mapper.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/value_objects/order_id.dart';
import 'package:fixit/domain/value_objects/order_status.dart';

void main() {
  group('OrderMapper', () {
    group('fromMap', () {
      test('should convert map to OrderEntity', () {
        // Arrange
        final map = {
          'id': 'OS-001',
          'status': 'ABERTA',
          'prioridade': 'ALTA',
          'tipo': 'MANUTENCAO',
          'problemDescription': 'Test problem',
          'equipmentBrand': 'Brand X',
          'equipmentModel': 'Model Y',
          'equipamentoId': 'equip-001',
          'checklistId': 'check-001',
          'clienteId': 'client-001',
          'criador': {'id': 'user-001'},
          'responsavelId': 'tech-001',
          'dataPrevista': Timestamp.fromDate(DateTime(2025, 6, 15)),
          'dataCriacao': Timestamp.fromDate(DateTime(2025, 6, 1)),
          'dataFinalizacao': null,
          'dataInicioExecucao': null,
          'tempoExecucaoMinutos': null,
          'checklistInstanciado': <Map<String, dynamic>>[],
        };

        // Act
        final entity = OrderMapper.fromMap(map, 'doc-001');

        // Assert
        expect(entity.id.value, equals('OS-001'));
        expect(entity.status, equals(OrderStatus.aberta));
        expect(entity.priority, equals(Priority.alta));
        expect(entity.orderType, equals(OrderType.manutencao));
        expect(entity.problemDescription, equals('Test problem'));
        expect(entity.equipmentBrand, equals('Brand X'));
        expect(entity.equipmentModel, equals('Model Y'));
        expect(entity.equipmentId, equals('equip-001'));
        expect(entity.checklistId, equals('check-001'));
        expect(entity.clientId, equals('client-001'));
        expect(entity.creatorId, equals('user-001'));
        expect(entity.technicianId, equals('tech-001'));
        expect(entity.scheduledDate, isNotNull);
      });

      test('should use docId when id missing in map', () {
        // Arrange
        final map = <String, dynamic>{
          'status': 'ATRIBUIDA',
          'prioridade': 'MEDIA',
          'tipo': 'INSTALACAO',
        };

        // Act
        final entity = OrderMapper.fromMap(map, 'doc-from-firestore');

        // Assert
        expect(entity.id.value, equals('doc-from-firestore'));
      });

      test('should default to media priority when missing', () {
        // Arrange
        final map = <String, dynamic>{
          'id': 'OS-002',
          'status': 'CONCLUIDA',
        };

        // Act
        final entity = OrderMapper.fromMap(map, 'doc-002');

        // Assert
        expect(entity.priority, equals(Priority.media));
      });

      test('should default to manutencao type when missing', () {
        // Arrange
        final map = <String, dynamic>{
          'id': 'OS-003',
          'status': 'CANCELADA',
        };

        // Act
        final entity = OrderMapper.fromMap(map, 'doc-003');

        // Assert
        expect(entity.orderType, equals(OrderType.manutencao));
      });

      test('should parse checklist execution items', () {
        // Arrange
        final map = {
          'id': 'OS-004',
          'status': 'EM_ANDAMENTO',
          'prioridade': 'BAIXA',
          'tipo': 'INSPEÇÃO',
          'checklistInstanciado': [
            {
              'id': 'item-1',
              'descricao': 'Check oil',
              'obrigatorio': true,
              'obrigatorioFoto': false,
              'critico': false,
              'completed': true,
              'observacao': 'OK',
              'completedAt': Timestamp.fromDate(DateTime(2025, 6, 2)),
              'completedBy': 'tech-001',
            },
            {
              'id': 'item-2',
              'descricao': 'Check filters',
              'obrigatorio': false,
              'obrigatorioFoto': true,
              'critico': true,
              'completed': false,
            },
          ],
        };

        // Act
        final entity = OrderMapper.fromMap(map, 'doc-004');

        // Assert
        expect(entity.checklistExecution.length, equals(2));
        expect(entity.checklistExecution[0].id, equals('item-1'));
        expect(entity.checklistExecution[0].completed, isTrue);
        expect(entity.checklistExecution[0].observation, equals('OK'));
        expect(entity.checklistExecution[1].requiredPhoto, isTrue);
      });
    });

    group('toMap', () {
      test('should convert OrderEntity to map', () {
        // Arrange
        final entity = OrderEntity(
          id: OrderId('OS-001'),
          status: OrderStatus.aberta,
          priority: Priority.media,
          orderType: OrderType.manutencao,
          problemDescription: 'Test problem',
          clientId: 'client-001',
          creatorId: 'user-001',
          technicianId: 'tech-001',
          createdAt: DateTime(2025, 6, 1),
          checklistExecution: const [],
        );

        // Act
        final map = OrderMapper.toMap(entity);

        // Assert
        expect(map['id'], equals('OS-001'));
        expect(map['status'], equals('ABERTA'));
        expect(map['prioridade'], equals('MEDIA'));
        expect(map['tipo'], equals('MANUTENCAO'));
        expect(map['problemDescription'], equals('Test problem'));
        expect(map['clienteId'], equals('client-001'));
        expect(map['criador'], equals({'id': 'user-001'}));
        expect(map['responsavelId'], equals('tech-001'));
      });

      test('should omit null optional fields', () {
        // Arrange
        final entity = OrderEntity(
          id: OrderId('OS-002'),
          status: OrderStatus.atribuida,
          priority: Priority.alta,
          orderType: OrderType.inspecao,
        );

        // Act
        final map = OrderMapper.toMap(entity);

        // Assert
        expect(map.containsKey('problemDescription'), isFalse);
        expect(map.containsKey('equipmentBrand'), isFalse);
        expect(map.containsKey('clienteId'), isFalse);
      });

      test('should include scheduledDate as Timestamp', () {
        // Arrange
        final scheduledDate = DateTime(2025, 6, 15);
        final entity = OrderEntity(
          id: OrderId('OS-003'),
          status: OrderStatus.emAndamento,
          priority: Priority.urgente,
          orderType: OrderType.calibracao,
          scheduledDate: scheduledDate,
        );

        // Act
        final map = OrderMapper.toMap(entity);

        // Assert
        expect(map['dataPrevista'], isA<Timestamp>());
        expect((map['dataPrevista'] as Timestamp).toDate(), equals(scheduledDate));
      });

      test('should serialize checklist execution items', () {
        // Arrange
        final entity = OrderEntity(
          id: OrderId('OS-004'),
          status: OrderStatus.emRevisao,
          priority: Priority.baixa,
          orderType: OrderType.manutencao,
          checklistExecution: [
            ChecklistItemExecution(
              id: 'item-1',
              description: 'Test item',
              required: true,
              requiredPhoto: false,
              critical: false,
              completed: true,
              observation: 'Checked',
            ),
          ],
        );

        // Act
        final map = OrderMapper.toMap(entity);

        // Assert
        final checklist = map['checklistInstanciado'] as List;
        expect(checklist.length, equals(1));
        expect(checklist[0]['id'], equals('item-1'));
        expect(checklist[0]['descricao'], equals('Test item'));
        expect(checklist[0]['obrigatorio'], equals(true));
      });
    });

    group('roundtrip', () {
      test('should preserve data through fromMap -> toMap -> fromMap', () {
        // Arrange
        final originalMap = {
          'id': 'OS-RT-001',
          'status': 'EM_ANDAMENTO',
          'prioridade': 'ALTA',
          'tipo': 'MANUTENCAO',
          'problemDescription': 'Roundtrip test',
          'equipmentBrand': 'Test Brand',
          'equipmentModel': 'Test Model',
          'equipamentoId': 'equip-rt-001',
          'checklistId': 'check-rt-001',
          'clienteId': 'client-rt-001',
          'criador': {'id': 'user-rt-001'},
          'responsavelId': 'tech-rt-001',
          'checklistInstanciado': [
            {
              'id': 'check-item-1',
              'descricao': 'Required check',
              'obrigatorio': true,
              'obrigatorioFoto': true,
              'critico': true,
              'completed': true,
              'observacao': 'Done',
            },
          ],
        };

        // Act
        final entity = OrderMapper.fromMap(originalMap, 'doc-rt-001');
        final convertedMap = OrderMapper.toMap(entity);
        final roundtrippedEntity = OrderMapper.fromMap(convertedMap, 'doc-rt-001');

        // Assert
        expect(roundtrippedEntity.id.value, equals('OS-RT-001'));
        expect(roundtrippedEntity.status, equals(OrderStatus.emAndamento));
        expect(roundtrippedEntity.priority, equals(Priority.alta));
        expect(roundtrippedEntity.problemDescription, equals('Roundtrip test'));
        expect(roundtrippedEntity.equipmentBrand, equals('Test Brand'));
        expect(roundtrippedEntity.clientId, equals('client-rt-001'));
        expect(roundtrippedEntity.creatorId, equals('user-rt-001'));
        expect(roundtrippedEntity.technicianId, equals('tech-rt-001'));
        expect(roundtrippedEntity.checklistExecution.length, equals(1));
        expect(roundtrippedEntity.checklistExecution[0].id, equals('check-item-1'));
        expect(roundtrippedEntity.checklistExecution[0].completed, isTrue);
      });
    });
  });
}