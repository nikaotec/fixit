import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fixit/domain/domain.dart';
import 'package:fixit/data/mappers/client_mapper.dart';

class FirestoreClientRepository implements ClientRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreClientRepository({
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
      _firestore.collection('companies').doc(_companyId).collection('clients');

  @override
  Future<List<ClientEntity>> getAll() async {
    final snapshot = await _collection.orderBy('nome').get();
    return snapshot.docs
        .map((doc) => ClientMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  @override
  Future<ClientEntity?> getById(ClientId id) async {
    final doc = await _collection.doc(id.value).get();
    if (!doc.exists) return null;
    return ClientMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  @override
  Future<ClientEntity> save(ClientEntity client) async {
    final data = ClientMapper.toMap(client);
    final docRef = _collection.doc(client.id.value);
    await docRef.set(data);
    final saved = await docRef.get();
    return ClientMapper.fromMap(saved.data() as Map<String, dynamic>, saved.id);
  }

  @override
  Future<void> delete(ClientId id) async {
    await _collection.doc(id.value).delete();
  }

  @override
  Stream<List<ClientEntity>> watchAll() {
    return _collection
        .orderBy('nome')
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => ClientMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }

  @override
  Stream<ClientEntity?> watchById(ClientId id) {
    return _collection.doc(id.value).snapshots().map((doc) {
      if (!doc.exists) return null;
      return ClientMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    });
  }

  @override
  Future<List<ClientEntity>> getByType(ClientType type) async {
    final snapshot = await _collection.where('tipo', isEqualTo: type.value).get();
    return snapshot.docs
        .map((doc) => ClientMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  @override
  Future<List<ClientEntity>> searchByName(String query) async {
    final snapshot = await _collection
        .where('nome', isGreaterThanOrEqualTo: query)
        .where('nome', isLessThanOrEqualTo: query + '\uf8ff')
        .get();
    return snapshot.docs
        .map((doc) => ClientMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }
}