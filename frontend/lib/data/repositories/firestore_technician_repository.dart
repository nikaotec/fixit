import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fixit/domain/domain.dart';
import 'package:fixit/data/mappers/technician_mapper.dart';

class FirestoreTechnicianRepository implements TechnicianRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreTechnicianRepository({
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
      _firestore.collection('companies').doc(_companyId).collection('technicians');

  @override
  Future<List<TechnicianEntity>> getAll() async {
    final snapshot = await _collection.orderBy('nome').get();
    return snapshot.docs
        .map((doc) => TechnicianMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  @override
  Future<TechnicianEntity?> getById(TechnicianId id) async {
    final doc = await _collection.doc(id.value).get();
    if (!doc.exists) return null;
    return TechnicianMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  @override
  Future<TechnicianEntity> save(TechnicianEntity technician) async {
    final data = TechnicianMapper.toMap(technician);
    final docRef = _collection.doc(technician.id.value);
    await docRef.set(data);
    final saved = await docRef.get();
    return TechnicianMapper.fromMap(saved.data() as Map<String, dynamic>, saved.id);
  }

  @override
  Future<void> delete(TechnicianId id) async {
    await _collection.doc(id.value).delete();
  }

  @override
  Stream<List<TechnicianEntity>> watchAll() {
    return _collection
        .orderBy('nome')
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => TechnicianMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }

  @override
  Stream<TechnicianEntity?> watchById(TechnicianId id) {
    return _collection.doc(id.value).snapshots().map((doc) {
      if (!doc.exists) return null;
      return TechnicianMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    });
  }

  @override
  Future<List<TechnicianEntity>> getBySpecialty(String specialty) async {
    final snapshot = await _collection.where('specialties', arrayContains: specialty).get();
    return snapshot.docs
        .map((doc) => TechnicianMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  @override
  Future<List<TechnicianEntity>> getAvailable() async {
    final snapshot = await _collection.where('isAvailable', isEqualTo: true).get();
    return snapshot.docs
        .map((doc) => TechnicianMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  @override
  Future<TechnicianEntity?> getByEmail(String email) async {
    final snapshot = await _collection.where('email', isEqualTo: email).limit(1).get();
    if (snapshot.docs.isEmpty) return null;
    final doc = snapshot.docs.first;
    return TechnicianMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }
}