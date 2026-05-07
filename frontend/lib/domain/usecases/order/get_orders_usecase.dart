import 'package:dartz/dartz.dart';
import 'package:fixit/core/error/failures.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/repositories/order_repository.dart';
import 'package:fixit/domain/usecases/usecase.dart';

class GetOrdersUseCase implements UseCase<List<OrderEntity>, NoParams> {
  final OrderRepository repository;

  GetOrdersUseCase(this.repository);

  @override
  Future<Either<Failure, List<OrderEntity>>> call(NoParams params) async {
    try {
      final orders = await repository.getAll();
      return Right(orders);
    } catch (e) {
      return Left(FirestoreFailure(e.toString()));
    }
  }
}