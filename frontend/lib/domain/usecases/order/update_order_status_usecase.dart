import 'package:dartz/dartz.dart';
import 'package:fixit/core/error/failures.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/repositories/order_repository.dart';
import 'package:fixit/domain/usecases/usecase.dart';
import 'package:fixit/domain/value_objects/order_id.dart';
import 'package:fixit/domain/value_objects/order_status.dart';

class UpdateOrderStatusParams {
  final OrderId orderId;
  final OrderStatus newStatus;
  final String? updatedBy;

  const UpdateOrderStatusParams({
    required this.orderId,
    required this.newStatus,
    this.updatedBy,
  });
}

class UpdateOrderStatusUseCase implements UseCase<OrderEntity, UpdateOrderStatusParams> {
  final OrderRepository repository;

  UpdateOrderStatusUseCase(this.repository);

  @override
  Future<Either<Failure, OrderEntity>> call(UpdateOrderStatusParams params) async {
    try {
      final existingOrder = await repository.getById(params.orderId);
      if (existingOrder == null) {
        return Left(FirestoreFailure('Ordem não encontrada: ${params.orderId.value}'));
      }

      final canTransition = _validateTransition(existingOrder.status, params.newStatus);
      if (!canTransition) {
        return Left(ValidationFailure('Transição inválida'));
      }

      final updatedOrder = existingOrder.copyWith(status: params.newStatus);
      final orderWithTimestamp = params.newStatus.isFinal
          ? updatedOrder.copyWith(finishedAt: DateTime.now())
          : updatedOrder;

      return Right(await repository.save(orderWithTimestamp));
    } catch (e) {
      return Left(FirestoreFailure(e.toString()));
    }
  }

  bool _validateTransition(OrderStatus from, OrderStatus to) {
    final validTransitions = {
      OrderStatus.aberta: [OrderStatus.atribuida, OrderStatus.cancelada],
      OrderStatus.atribuida: [OrderStatus.emAndamento, OrderStatus.cancelada],
      OrderStatus.emAndamento: [OrderStatus.emRevisao, OrderStatus.cancelada],
      OrderStatus.emRevisao: [OrderStatus.concluida, OrderStatus.emAndamento, OrderStatus.cancelada],
    };
    return validTransitions[from]?.contains(to) ?? false;
  }
}