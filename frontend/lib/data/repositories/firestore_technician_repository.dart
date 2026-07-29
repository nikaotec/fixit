import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fixit/domain/domain.dart';
import 'package:fixit/data/mappers/technician_mapper.dart';
import 'package:fixit/services/firestore_helper.dart';

class FirestoreTechnicianRepository implements TechnicianRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreTechnicianRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  @override
  Future<List<TechnicianEntity>> getAll() async {
    final companyId = await FirestoreHelper.getCompanyId();
    final snapshot = await _firestore
        .collection('users')
        .where('companyId', isEqualTo: companyId)
        .get();
    
    final techs = snapshot.docs
        .map((doc) => TechnicianMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
    
    techs.sort((a, b) => a.name.compareTo(b.name));
    return techs;
  }

  @override
  Future<TechnicianEntity?> getById(TechnicianId id) async {
    final doc = await _firestore.collection('users').doc(id.value).get();
    if (!doc.exists) return null;
    return TechnicianMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  @override
  Future<TechnicianEntity> save(TechnicianEntity technician) async {
    final companyId = await FirestoreHelper.getCompanyId();
    final data = TechnicianMapper.toMap(technician);
    data['companyId'] = companyId;
    
    final docRef = _firestore.collection('users').doc(technician.id.value);
    await docRef.set(data, SetOptions(merge: true));
    
    final saved = await docRef.get();
    return TechnicianMapper.fromMap(saved.data() as Map<String, dynamic>, saved.id);
  }

  @override
  Future<void> delete(TechnicianId id) async {
    await _firestore.collection('users').doc(id.value).delete();
  }

  @override
  Stream<List<TechnicianEntity>> watchAll() {
    return Stream.fromFuture(FirestoreHelper.getCompanyId()).asyncExpand((companyId) {
      return _firestore
          .collection('users')
          .where('companyId', isEqualTo: companyId)
          .snapshots()
          .map((snap) {
            final list = snap.docs
                .map((doc) => TechnicianMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id))
                .toList();
            list.sort((a, b) => a.name.compareTo(b.name));
            return list;
          });
    });
  }

  @override
  Stream<TechnicianEntity?> watchById(TechnicianId id) {
    return _firestore.collection('users').doc(id.value).snapshots().map((doc) {
      if (!doc.exists) return null;
      return TechnicianMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    });
  }

  @override
  Future<List<TechnicianEntity>> getBySpecialty(String specialty) async {
    final companyId = await FirestoreHelper.getCompanyId();
    final snapshot = await _firestore
        .collection('users')
        .where('companyId', isEqualTo: companyId)
        .where('specialties', arrayContains: specialty)
        .get();
    
    return snapshot.docs
        .map((doc) => TechnicianMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  @override
  Future<List<TechnicianEntity>> getAvailable() async {
    final companyId = await FirestoreHelper.getCompanyId();
    final snapshot = await _firestore
        .collection('users')
        .where('companyId', isEqualTo: companyId)
        .where('isAvailable', isEqualTo: true)
        .get();
    
    return snapshot.docs
        .map((doc) => TechnicianMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  @override
  Future<TechnicianEntity?> getByEmail(String email) async {
    final companyId = await FirestoreHelper.getCompanyId();
    final snapshot = await _firestore
        .collection('users')
        .where('companyId', isEqualTo: companyId)
        .where('email', isEqualTo: email)
        .limit(1)
        .get();
    
    if (snapshot.docs.isEmpty) return null;
    final doc = snapshot.docs.first;
    return TechnicianMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  @override
  Future<List<TechnicianEntity>> search(String query) async {
    final all = await getAll();
    final lowerQuery = query.toLowerCase().trim();
    if (lowerQuery.isEmpty) return all;
    return all.where((tech) {
      return tech.name.toLowerCase().contains(lowerQuery) ||
          tech.email.toLowerCase().contains(lowerQuery);
    }).toList();
  }
}