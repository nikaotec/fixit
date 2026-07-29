import 'package:dartz/dartz.dart';
import 'package:fixit/core/error/failures.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/repositories/order_repository.dart';
import 'package:fixit/domain/usecases/usecase.dart';
import 'package:fixit/domain/value_objects/order_id.dart';

class GetOrderByIdUseCase implements UseCase<OrderEntity?, OrderId> {
  final OrderRepository repository;

  GetOrderByIdUseCase(this.repository);

  @override
  Future<Either<Failure, OrderEntity?>> call(OrderId id) async {
    try {
      final order = await repository.getById(id);
      if (order != null) {
        return Right(order);
      }
      return Left(FirestoreFailure('Ordem não encontrada: ${id.value}'));
    } catch (e) {
      return Left(FirestoreFailure(e.toString()));
    }
  }
}