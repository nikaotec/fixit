import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fixit/domain/entities/equipment/equipment_entity.dart';
import 'package:fixit/domain/repositories/equipment_repository.dart';
import 'package:fixit/domain/value_objects/client_id.dart';
import 'package:fixit/domain/value_objects/equipment_id.dart';
import 'package:fixit/data/mappers/equipment_mapper.dart';

Map<String, dynamic> _castMap(Object? data) {
  if (data is Map<String, dynamic>) return data;
  return Map<String, dynamic>.from(data as Map);
}

class FirestoreEquipmentRepository implements EquipmentRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreEquipmentRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String get _companyId {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Usuário não autenticado');
    return user.uid;
  }

  CollectionReference get _collection =>
      _firestore.collection('companies').doc(_companyId).collection('equipment');

  @override
  Future<List<EquipmentEntity>> getAll() async {
    final snapshot = await _collection.orderBy('name').get();
    return snapshot.docs
        .map((doc) => EquipmentMapper.fromMap(_castMap(doc.data()), doc.id))
        .toList();
  }

  @override
  Future<EquipmentEntity?> getById(EquipmentId id) async {
    final doc = await _collection.doc(id.value).get();
    if (!doc.exists) return null;
    return EquipmentMapper.fromMap(_castMap(doc.data()), doc.id);
  }

  @override
  Future<EquipmentEntity> save(EquipmentEntity equipment) async {
    final data = EquipmentMapper.toMap(equipment);
    final docRef = _collection.doc(equipment.id.value);
    await docRef.set(data);
    final saved = await docRef.get();
    return EquipmentMapper.fromMap(_castMap(saved.data()), saved.id);
  }

  @override
  Future<void> delete(EquipmentId id) async {
    await _collection.doc(id.value).delete();
  }

  @override
  Stream<List<EquipmentEntity>> watchAll() {
    return _collection
        .orderBy('name')
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => EquipmentMapper.fromMap(_castMap(doc.data()), doc.id))
            .toList());
  }

  @override
  Stream<EquipmentEntity?> watchById(EquipmentId id) {
    return _collection.doc(id.value).snapshots().map((doc) {
      if (!doc.exists) return null;
      return EquipmentMapper.fromMap(_castMap(doc.data()), doc.id);
    });
  }

  @override
  Future<List<EquipmentEntity>> getByClientId(ClientId clientId) async {
    final snapshot = await _collection
        .where('clientId', isEqualTo: clientId.value)
        .orderBy('name')
        .get();
    return snapshot.docs
        .map((doc) => EquipmentMapper.fromMap(_castMap(doc.data()), doc.id))
        .toList();
  }

  @override
  Future<List<EquipmentEntity>> searchByCode(String code) async {
    final snapshot = await _collection
        .where('code', isGreaterThanOrEqualTo: code)
        .where('code', isLessThanOrEqualTo: '$code\uf8ff')
        .get();
    return snapshot.docs
        .map((doc) => EquipmentMapper.fromMap(_castMap(doc.data()), doc.id))
        .toList();
  }

  @override
  Future<List<EquipmentEntity>> searchByName(String query) async {
    final snapshot = await _collection
        .where('name', isGreaterThanOrEqualTo: query)
        .where('name', isLessThanOrEqualTo: '$query\uf8ff')
        .get();
    return snapshot.docs
        .map((doc) => EquipmentMapper.fromMap(_castMap(doc.data()), doc.id))
        .toList();
  }
}