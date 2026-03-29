import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:fixit/models/order.dart';

void main() {
  group('Order Model Tests', () {
    final equipment = Equipamento(
      id: 'eq1',
      nome: 'Ar Condicionado',
      codigo: 'AC-001',
      qrCode: 'qr-ac-001',
    );

    final checklist = Checklist(
      id: 'chk1',
      nome: 'Manutenção AC',
      itens: [
        ChecklistItem(
          id: 'i1',
          descricao: 'Limpar filtro',
          obrigatorioFoto: false,
          critico: false,
        ),
      ],
    );

    final testOrder = Order(
      id: 'order1',
      status: 'ABERTA',
      priority: 'ALTA',
      orderType: 'PREVENTIVA',
      equipamento: equipment,
      checklist: checklist,
      dataCriacao: DateTime(2023, 10, 1),
    );

    test('toMap converts perfectly including Timestamps', () {
      final map = testOrder.toMap();

      expect(map['status'], 'ABERTA');
      expect(map['prioridade'], 'ALTA');
      expect(map['tipo'], 'PREVENTIVA');
      expect(map['equipamentoId'], 'eq1');
      expect(map['checklistId'], 'chk1');
      expect(map['dataCriacao'], isA<Timestamp>());
      expect((map['dataCriacao'] as Timestamp).toDate(), DateTime(2023, 10, 1));
    });

    test('fromMap parses map correctly handling nulls and Timestamps', () {
      final map = {
        'status': 'EM_ANDAMENTO',
        'prioridade': 'BAIXA',
        'tipo': 'CORRETIVA',
        'equipamento': {
          'id': 'eq2',
          'nome': 'Geladeira',
          'codigo': 'GL-01',
          'qrCode': 'qr-123',
        },
        'equipamentoId': 'eq2',
        'checklist': {'id': 'c2', 'nome': 'Limpeza'},
        'checklistId': 'c2',
        'dataCriacao': Timestamp.fromDate(DateTime(2023, 11, 1)),
      };

      final order = Order.fromMap(map, 'docId');

      expect(order.id, 'docId');
      expect(order.status, 'EM_ANDAMENTO');
      expect(order.priority, 'BAIXA');
      expect(order.orderType, 'CORRETIVA');
      expect(order.equipamento.id, 'eq2');
      expect(order.equipamento.nome, 'Geladeira');
      expect(order.dataCriacao, DateTime(2023, 11, 1));
    });

    test('fromMap uses default values when fields are missing', () {
      final map = <String, dynamic>{
        'equipamentoId': 'eq3',
        'checklistId': 'chk3',
      };

      final order = Order.fromMap(map, 'doc3');

      expect(order.status, 'ABERTA'); // Default according to fromMap
      expect(order.priority, 'MEDIA');
      expect(order.orderType, 'MANUTENCAO');
      expect(order.dataCriacao, isNull);
    });

    test('copyWith creates new instance with overridden values', () {
      final updatedOrder = testOrder.copyWith(
        status: 'CONCLUIDA',
        tempoExecucaoMinutos: 45,
      );

      // Verify changed fields
      expect(updatedOrder.status, 'CONCLUIDA');
      expect(updatedOrder.tempoExecucaoMinutos, 45);

      // Verify unchanged fields
      expect(updatedOrder.id, 'order1');
      expect(updatedOrder.priority, 'ALTA');
      expect(updatedOrder.dataCriacao, DateTime(2023, 10, 1));
      expect(updatedOrder.equipamento.id, 'eq1');
    });
  });
}
