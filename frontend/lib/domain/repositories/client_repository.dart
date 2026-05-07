import 'package:fixit/domain/entities/client/client_entity.dart';
import 'package:fixit/domain/value_objects/client_id.dart';
import 'package:fixit/domain/value_objects/client_type.dart';

abstract class ClientRepository {
  Future<List<ClientEntity>> getAll();
  Future<ClientEntity?> getById(ClientId id);
  Future<ClientEntity> save(ClientEntity client);
  Future<void> delete(ClientId id);
  Stream<List<ClientEntity>> watchAll();
  Stream<ClientEntity?> watchById(ClientId id);

  // Query methods
  Future<List<ClientEntity>> getByType(ClientType type);
  Future<List<ClientEntity>> searchByName(String query);
}