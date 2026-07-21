import 'package:flutter_test/flutter_test.dart';
import 'package:fixit/models/order.dart';
import 'package:fixit/utils/kpi_calculator.dart';

void main() {
  group('KpiCalculator', () {
    final mockEquipamento = Equipamento(
      id: 'eq1',
      nome: 'Equipamento Teste',
      codigo: 'EQ-001',
      qrCode: 'qr-001',
    );

    final mockChecklist = Checklist(
      id: 'chk1',
      nome: 'Checklist Teste',
      itens: [],
    );

    final mockTecnico1 = UserSummary(
      id: 't1',
      name: 'Técnico 1',
      email: 'tech1@test.com',
    );

    final mockTecnico2 = UserSummary(
      id: 't2',
      name: 'Técnico 2',
      email: 'tech2@test.com',
    );

    group('calculateTMA', () {
      test('should return "-" when order list is empty', () {
        expect(KpiCalculator.calculateTMA([]), equals('-'));
      });

      test('should return "-" when no orders are finalized', () {
        final orders = [
          Order(
            id: '1',
            status: 'ABERTA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
          ),
          Order(
            id: '2',
            status: 'EM_ANDAMENTO',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
          ),
        ];

        expect(KpiCalculator.calculateTMA(orders), equals('-'));
      });

      test('should calculate TMA using tempoExecucaoMinutos', () {
        final orders = [
          Order(
            id: '1',
            status: 'FINALIZADA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
            tempoExecucaoMinutos: 45,
          ),
          Order(
            id: '2',
            status: 'FINALIZADA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
            tempoExecucaoMinutos: 15,
          ),
        ];

        // Média = (45 + 15) / 2 = 30m
        expect(KpiCalculator.calculateTMA(orders), equals('30m'));
      });

      test('should calculate TMA using dates difference when tempoExecucaoMinutos is null', () {
        final now = DateTime.now();
        final orders = [
          Order(
            id: '1',
            status: 'FINALIZADA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
            dataInicioExecucao: now.subtract(const Duration(minutes: 90)),
            dataFinalizacao: now,
          ),
        ];

        // Média = 90 minutos -> 1h 30m
        expect(KpiCalculator.calculateTMA(orders), equals('1h 30m'));
      });

      test('should handle TMA exactly in hours', () {
        final orders = [
          Order(
            id: '1',
            status: 'FINALIZADA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
            tempoExecucaoMinutos: 120,
          ),
        ];

        expect(KpiCalculator.calculateTMA(orders), equals('2h'));
      });

      test('should return "-" when execution times are null or invalid', () {
        final orders = [
          Order(
            id: '1',
            status: 'FINALIZADA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
          ),
        ];

        expect(KpiCalculator.calculateTMA(orders), equals('-'));
      });
    });

    group('calculateCompletionRate', () {
      test('should return 0% when order list is empty', () {
        expect(KpiCalculator.calculateCompletionRate([]), equals('0%'));
      });

      test('should return correct completion percentage', () {
        final orders = [
          Order(
            id: '1',
            status: 'FINALIZADA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
          ),
          Order(
            id: '2',
            status: 'ABERTA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
          ),
          Order(
            id: '3',
            status: 'FINALIZADA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
          ),
        ];

        // 2 de 3 concluídas = 66.66% -> round = 67%
        expect(KpiCalculator.calculateCompletionRate(orders), equals('67%'));
      });
    });

    group('calculateTechPerformance', () {
      test('should ignore orders without assigned technicians', () {
        final orders = [
          Order(
            id: '1',
            status: 'FINALIZADA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
            responsavel: null,
          ),
        ];

        expect(KpiCalculator.calculateTechPerformance(orders), isEmpty);
      });

      test('should rank technicians and calculate completed count and TMA', () {
        final orders = [
          Order(
            id: '1',
            status: 'FINALIZADA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
            responsavel: mockTecnico1,
            tempoExecucaoMinutos: 30,
          ),
          Order(
            id: '2',
            status: 'FINALIZADA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
            responsavel: mockTecnico2,
            tempoExecucaoMinutos: 120,
          ),
          Order(
            id: '3',
            status: 'FINALIZADA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
            responsavel: mockTecnico1,
            tempoExecucaoMinutos: 90,
          ),
          Order(
            id: '4',
            status: 'ABERTA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
            responsavel: mockTecnico2,
          ),
        ];

        final performance = KpiCalculator.calculateTechPerformance(orders);

        expect(performance.length, equals(2));

        // Técnico 1 deve estar em primeiro (2 ordens concluídas vs 1 do Técnico 2)
        expect(performance[0].name, equals('Técnico 1'));
        expect(performance[0].completedCount, equals(2));
        // TMA Técnico 1: (30 + 90) / 2 = 60m -> 1h
        expect(performance[0].tma, equals('1h'));

        // Técnico 2 deve estar em segundo (1 ordem concluída)
        expect(performance[1].name, equals('Técnico 2'));
        expect(performance[1].completedCount, equals(1));
        // TMA Técnico 2: 120m -> 2h
        expect(performance[1].tma, equals('2h'));
      });

      test('should return 0 completed count and "-" TMA if technician has no finalized orders', () {
        final orders = [
          Order(
            id: '1',
            status: 'ABERTA',
            priority: 'MEDIA',
            orderType: 'MANUTENCAO',
            equipamento: mockEquipamento,
            checklist: mockChecklist,
            responsavel: mockTecnico1,
          ),
        ];

        final performance = KpiCalculator.calculateTechPerformance(orders);

        expect(performance.length, equals(1));
        expect(performance[0].name, equals('Técnico 1'));
        expect(performance[0].completedCount, equals(0));
        expect(performance[0].tma, equals('-'));
      });
    });
  });
}
