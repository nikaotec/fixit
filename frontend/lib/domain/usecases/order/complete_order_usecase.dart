import 'package:dartz/dartz.dart';
import 'package:fixit/core/error/failures.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/value_objects/order_status.dart';
import 'package:fixit/domain/repositories/order_repository.dart';
import 'package:fixit/domain/usecases/usecase.dart';
import 'package:fixit/domain/value_objects/order_id.dart';

class CompleteOrderParams {
  final OrderId orderId;
  final String? technicianId;
  final List<ChecklistItemExecution>? checklistExecution;

  const CompleteOrderParams({
    required this.orderId,
    this.technicianId,
    this.checklistExecution,
  });
}

class CompleteOrderUseCase implements UseCase<OrderEntity, CompleteOrderParams> {
  final OrderRepository repository;

  CompleteOrderUseCase(this.repository);

  @override
  Future<Either<Failure, OrderEntity>> call(CompleteOrderParams params) async {
    try {
      final existingOrder = await repository.getById(params.orderId);
      if (existingOrder == null) {
        return Left(FirestoreFailure('Ordem não encontrada: ${params.orderId.value}'));
      }

      final executionMinutes = existingOrder.executionStartAt != null
          ? DateTime.now().difference(existingOrder.executionStartAt!).inMinutes
          : null;

      final updatedOrder = existingOrder.copyWith(
        status: OrderStatus.concluida,
        finishedAt: DateTime.now(),
        checklistExecution: params.checklistExecution ?? existingOrder.checklistExecution,
        executionMinutes: executionMinutes,
      );

      return Right(await repository.save(updatedOrder));
    } catch (e) {
      return Left(FirestoreFailure(e.toString()));
    }
  }
}