import 'package:fixit/domain/entities/quotation/quotation_entity.dart';
import 'package:fixit/domain/value_objects/quotation_id.dart';
import 'package:fixit/domain/value_objects/order_id.dart';

abstract class QuotationRepository {
  Future<List<QuotationEntity>> getAll();
  Future<QuotationEntity?> getById(QuotationId id);
  Future<QuotationEntity> save(QuotationEntity quotation);
  Future<void> delete(QuotationId id);
  Stream<List<QuotationEntity>> watchAll();
  Stream<QuotationEntity?> watchById(QuotationId id);

  // Query methods
  Future<List<QuotationEntity>> getByOrderId(OrderId orderId);
  Future<List<QuotationEntity>> getByStatus(QuotationStatus status);
  Future<QuotationEntity?> getDraftByOrderId(OrderId orderId);
}