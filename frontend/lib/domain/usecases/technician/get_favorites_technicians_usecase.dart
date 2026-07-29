import 'package:dartz/dartz.dart';
import 'package:fixit/core/error/failures.dart';
import 'package:fixit/domain/entities/technician/technician_entity.dart';
import 'package:fixit/domain/repositories/technician_repository.dart';
import 'package:fixit/domain/usecases/usecase.dart';
import 'package:fixit/domain/value_objects/technician_id.dart';

class GetFavoritesTechniciansParams {
  final List<String> favoriteUids;

  const GetFavoritesTechniciansParams({required this.favoriteUids});
}

class GetFavoritesTechniciansUseCase implements UseCase<List<TechnicianEntity>, GetFavoritesTechniciansParams> {
  final TechnicianRepository repository;

  GetFavoritesTechniciansUseCase(this.repository);

  @override
  Future<Either<Failure, List<TechnicianEntity>>> call(GetFavoritesTechniciansParams params) async {
    try {
      final List<TechnicianEntity> favorites = [];
      
      for (final uid in params.favoriteUids) {
        final technician = await repository.getById(TechnicianId(uid));
        if (technician != null) {
          favorites.add(technician);
        }
      }
      
      return Right(favorites);
    } catch (e) {
      return Left(FirestoreFailure(e.toString()));
    }
  }
}
