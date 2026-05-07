import 'package:fixit/domain/entities/equipment/equipment_entity.dart';
import 'package:fixit/domain/value_objects/equipment_id.dart';
import 'package:fixit/domain/value_objects/client_id.dart';

abstract class EquipmentRepository {
  Future<List<EquipmentEntity>> getAll();
  Future<EquipmentEntity?> getById(EquipmentId id);
  Future<EquipmentEntity> save(EquipmentEntity equipment);
  Future<void> delete(EquipmentId id);
  Stream<List<EquipmentEntity>> watchAll();
  Stream<EquipmentEntity?> watchById(EquipmentId id);

  // Query methods
  Future<List<EquipmentEntity>> getByClientId(ClientId clientId);
  Future<List<EquipmentEntity>> searchByCode(String code);
  Future<List<EquipmentEntity>> searchByName(String query);
}