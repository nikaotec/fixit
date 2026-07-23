import '../entities/technician_availability.dart';
import '../entities/schedule_block.dart';
import '../../models/order.dart';

abstract class ScheduleRepository {
  Future<TechnicianAvailability> getAvailability(String userId);
  Future<void> saveAvailability(TechnicianAvailability availability);

  Future<List<ScheduleBlock>> getBlocks(String userId, DateTime date);
  Future<void> addBlock(ScheduleBlock block);
  Future<void> deleteBlock(String blockId);

  Stream<List<Order>> streamAssignedOrders(String userId);
  Stream<List<Order>> streamCompanyAssignedOrders();

  Future<void> updateOrderStatus(String orderId, String newStatus, {String? reason});
  Future<void> assignOrderToTechnician(String orderId, String technicianId, DateTime scheduledDate);
}
