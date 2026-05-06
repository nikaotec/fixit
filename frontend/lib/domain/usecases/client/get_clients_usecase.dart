import 'package:dartz/dartz.dart';
import 'package:fixit/core/error/failures.dart';
import 'package:fixit/domain/entities/client/client_entity.dart';
import 'package:fixit/domain/repositories/client_repository.dart';
import 'package:fixit/domain/usecases/usecase.dart';
import 'package:fixit/domain/value_objects/client_type.dart';

class GetClientsParams {
  final bool? activeOnly;
  final String? searchQuery;
  final String? type;

  const GetClientsParams({
    this.activeOnly,
    this.searchQuery,
    this.type,
  });
}

class GetClientsUseCase implements UseCase<List<ClientEntity>, GetClientsParams> {
  final ClientRepository repository;

  GetClientsUseCase(this.repository);

  @override
  Future<Either<Failure, List<ClientEntity>>> call(GetClientsParams params) async {
    try {
      List<ClientEntity> clients;

      if (params.searchQuery != null && params.searchQuery!.isNotEmpty) {
        clients = await repository.searchByName(params.searchQuery!);
      } else if (params.type != null) {
        final clientType = _parseClientType(params.type!);
        clients = await repository.getByType(clientType);
      } else {
        clients = await repository.getAll();
      }

      // Filter active only if requested
      if (params.activeOnly == true) {
        clients = clients.where((c) => c.isActive).toList();
      }

      return right(clients);
    } catch (e) {
      return left(FirestoreFailure(message: e.toString()));
    }
  }

  ClientType _parseClientType(String type) {
    return ClientType.values.firstWhere(
      (t) => t.value.toUpperCase() == type.toUpperCase(),
      orElse: () => ClientType.company,
    );
  }
}