import 'package:dartz/dartz.dart';
import 'package:fixit/core/error/failures.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/repositories/order_repository.dart';
import 'package:fixit/domain/usecases/usecase.dart';
import 'package:fixit/domain/value_objects/order_id.dart';
import 'package:fixit/domain/value_objects/order_status.dart';

class StartOrderExecutionParams {
  final OrderId orderId;
  final String? technicianId;

  const StartOrderExecutionParams({
    required this.orderId,
    this.technicianId,
  });
}

class StartOrderExecutionUseCase implements UseCase<OrderEntity, StartOrderExecutionParams> {
  final OrderRepository repository;

  StartOrderExecutionUseCase(this.repository);

  @override
  Future<Either<Failure, OrderEntity>> call(StartOrderExecutionParams params) async {
    try {
      final existingOrder = await repository.getById(params.orderId);
      if (existingOrder == null) {
        return Left(FirestoreFailure('Ordem não encontrada: ${params.orderId.value}'));
      }

      final updatedOrder = existingOrder.copyWith(
        status: OrderStatus.emAndamento,
        executionStartAt: DateTime.now(),
      );

      return Right(await repository.save(updatedOrder));
    } catch (e) {
      return Left(FirestoreFailure(e.toString()));
    }
  }
}