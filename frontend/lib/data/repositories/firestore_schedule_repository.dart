import '../../domain/repositories/schedule_repository.dart';
import '../../domain/entities/technician_availability.dart';
import '../../domain/entities/schedule_block.dart';
import '../../models/order.dart';
import '../../services/firestore_schedule_service.dart';

class FirestoreScheduleRepository implements ScheduleRepository {
  @override
  Future<TechnicianAvailability> getAvailability(String userId) =>
      FirestoreScheduleService.getAvailability(userId);

  @override
  Future<void> saveAvailability(TechnicianAvailability availability) =>
      FirestoreScheduleService.saveAvailability(availability);

  @override
  Future<List<ScheduleBlock>> getBlocks(String userId, DateTime date) =>
      FirestoreScheduleService.getBlocks(userId, date);

  @override
  Future<void> addBlock(ScheduleBlock block) =>
      FirestoreScheduleService.addBlock(block);

  @override
  Future<void> deleteBlock(String blockId) =>
      FirestoreScheduleService.deleteBlock(blockId);

  @override
  Stream<List<Order>> streamAssignedOrders(String userId) =>
      FirestoreScheduleService.streamAssignedOrders(userId);

  @override
  Stream<List<Order>> streamCompanyAssignedOrders() =>
      FirestoreScheduleService.streamCompanyAssignedOrders();

  @override
  Future<void> updateOrderStatus(String orderId, String newStatus, {String? reason}) =>
      FirestoreScheduleService.updateOrderStatus(orderId, newStatus, reason: reason);

  @override
  Future<void> assignOrderToTechnician(
          String orderId, String technicianId, DateTime scheduledDate) =>
      FirestoreScheduleService.assignOrderToTechnician(
          orderId, technicianId, scheduledDate);
}
