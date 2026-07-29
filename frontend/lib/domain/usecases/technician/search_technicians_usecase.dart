import 'package:dartz/dartz.dart';
import 'package:fixit/core/error/failures.dart';
import 'package:fixit/domain/entities/technician/technician_entity.dart';
import 'package:fixit/domain/repositories/technician_repository.dart';
import 'package:fixit/domain/usecases/usecase.dart';

class SearchTechniciansParams {
  final String query;

  const SearchTechniciansParams({required this.query});
}

class SearchTechniciansUseCase implements UseCase<List<TechnicianEntity>, SearchTechniciansParams> {
  final TechnicianRepository repository;

  SearchTechniciansUseCase(this.repository);

  @override
  Future<Either<Failure, List<TechnicianEntity>>> call(SearchTechniciansParams params) async {
    try {
      final allTechnicians = await repository.getAll();
      
      final query = params.query.toLowerCase();
      final results = allTechnicians.where((tech) {
        return tech.name.toLowerCase().contains(query) ||
            tech.email.toLowerCase().contains(query);
      }).toList();
      
      return Right(results);
    } catch (e) {
      return Left(FirestoreFailure(e.toString()));
    }
  }
}
