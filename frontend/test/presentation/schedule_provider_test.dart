import 'package:flutter_test/flutter_test.dart';
import 'package:fixit/presentation/providers/schedule_provider.dart';
import 'package:fixit/domain/repositories/schedule_repository.dart';
import 'package:fixit/domain/entities/technician_availability.dart';
import 'package:fixit/domain/entities/schedule_block.dart';
import 'package:fixit/models/order.dart';

class MockScheduleRepository implements ScheduleRepository {
  TechnicianAvailability mockAvailability = const TechnicianAvailability(userId: 'tech1');
  List<ScheduleBlock> mockBlocks = [];
  List<Order> mockOrders = [];
  String? lastUpdatedStatus;
  String? lastRefusalReason;

  @override
  Future<TechnicianAvailability> getAvailability(String userId) async => mockAvailability;

  @override
  Future<void> saveAvailability(TechnicianAvailability availability) async {
    mockAvailability = availability;
  }

  @override
  Future<List<ScheduleBlock>> getBlocks(String userId, DateTime date) async => mockBlocks;

  @override
  Future<void> addBlock(ScheduleBlock block) async {
    mockBlocks.add(block);
  }

  @override
  Future<void> deleteBlock(String blockId) async {
    mockBlocks.removeWhere((b) => b.id == blockId);
  }

  @override
  Stream<List<Order>> streamAssignedOrders(String userId) => Stream.value(mockOrders);

  @override
  Stream<List<Order>> streamCompanyAssignedOrders() => Stream.value(mockOrders);

  @override
  Future<void> updateOrderStatus(String orderId, String newStatus, {String? reason}) async {
    lastUpdatedStatus = newStatus;
    lastRefusalReason = reason;
  }

  @override
  Future<void> assignOrderToTechnician(String orderId, String technicianId, DateTime scheduledDate) async {}
}

void main() {
  group('ScheduleProvider TDD Tests', () {
    late MockScheduleRepository mockRepo;
    late ScheduleProvider provider;

    setUp(() {
      mockRepo = MockScheduleRepository();
      provider = ScheduleProvider(repository: mockRepo);
    });

    test('deve inicializar com data de hoje', () {
      expect(provider.selectedDate.year, equals(DateTime.now().year));
      expect(provider.selectedDate.month, equals(DateTime.now().month));
    });

    test('deve aceitar uma ordem de serviço atribuída', () async {
      await provider.acceptOrder('os154');
      expect(mockRepo.lastUpdatedStatus, equals('ACEITA'));
    });

    test('deve recusar uma ordem de serviço com motivo', () async {
      await provider.refuseOrder('os154', 'Fora da minha rota');
      expect(mockRepo.lastUpdatedStatus, equals('AGUARDANDO_ATRIBUICAO'));
      expect(mockRepo.lastRefusalReason, equals('Fora da minha rota'));
    });

    test('deve transicionar status operacionais corretamente', () async {
      await provider.updateOrderStatus('os154', 'EM_DESLOCAMENTO');
      expect(mockRepo.lastUpdatedStatus, equals('EM_DESLOCAMENTO'));

      await provider.updateOrderStatus('os154', 'EM_ATENDIMENTO');
      expect(mockRepo.lastUpdatedStatus, equals('EM_ATENDIMENTO'));

      await provider.updateOrderStatus('os154', 'CONCLUIDA');
      expect(mockRepo.lastUpdatedStatus, equals('CONCLUIDA'));
    });
  });
}
