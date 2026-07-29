import 'package:dartz/dartz.dart';
import 'package:fixit/core/error/failures.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/repositories/order_repository.dart';
import 'package:fixit/domain/usecases/usecase.dart';
import 'package:fixit/domain/value_objects/order_id.dart';
import 'package:fixit/domain/value_objects/order_status.dart';
import 'package:fixit/domain/value_objects/client_id.dart';
import 'package:fixit/domain/value_objects/technician_id.dart';

class CreateOrderParams {
  final OrderId? id;
  final Priority priority;
  final OrderType orderType;
  final String? problemDescription;
  final ClientId? clientId;
  final String? equipmentId;
  final String? checklistId;
  final DateTime? scheduledDate;
  final TechnicianId? technicianId;
  final String creatorId;

  const CreateOrderParams({
    this.id,
    required this.priority,
    required this.orderType,
    this.problemDescription,
    this.clientId,
    this.equipmentId,
    this.checklistId,
    this.scheduledDate,
    this.technicianId,
    required this.creatorId,
  });
}

class CreateOrderUseCase implements UseCase<OrderEntity, CreateOrderParams> {
  final OrderRepository repository;

  CreateOrderUseCase(this.repository);

  @override
  Future<Either<Failure, OrderEntity>> call(CreateOrderParams params) async {
    try {
      final validationError = _validate(params);
      if (validationError != null) return Left(validationError);

      final orderId = params.id ?? OrderId.generate();
      final now = DateTime.now();

      final order = OrderEntity(
        id: orderId,
        status: OrderStatus.aberta,
        priority: params.priority,
        orderType: params.orderType,
        problemDescription: params.problemDescription,
        equipmentId: params.equipmentId,
        checklistId: params.checklistId,
        clientId: params.clientId?.value,
        creatorId: params.creatorId,
        technicianId: params.technicianId?.value,
        scheduledDate: params.scheduledDate,
        createdAt: now,
      );

      final saved = await repository.save(order);
      return Right(saved);
    } catch (e) {
      return Left(FirestoreFailure(e.toString()));
    }
  }

  Failure? _validate(CreateOrderParams params) {
    if (params.creatorId.isEmpty) {
      return const ValidationFailure('ID do criador é obrigatório');
    }
    return null;
  }
}