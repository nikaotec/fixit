import 'package:fixit/domain/entities/technician/technician_entity.dart';
import 'package:fixit/domain/value_objects/technician_id.dart';

abstract class TechnicianRepository {
  Future<List<TechnicianEntity>> getAll();
  Future<TechnicianEntity?> getById(TechnicianId id);
  Future<TechnicianEntity> save(TechnicianEntity technician);
  Future<void> delete(TechnicianId id);
  Stream<List<TechnicianEntity>> watchAll();
  Stream<TechnicianEntity?> watchById(TechnicianId id);

  // Query methods
  Future<List<TechnicianEntity>> getBySpecialty(String specialty);
  Future<List<TechnicianEntity>> getAvailable();
  Future<TechnicianEntity?> getByEmail(String email);
  Future<List<TechnicianEntity>> search(String query);
}