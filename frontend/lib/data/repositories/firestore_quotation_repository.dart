import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fixit/domain/domain.dart';
import 'package:fixit/data/mappers/quotation_mapper.dart';

Map<String, dynamic> _castMap(Object? data) {
  if (data is Map<String, dynamic>) return data;
  return Map<String, dynamic>.from(data as Map);
}

class FirestoreQuotationRepository implements QuotationRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreQuotationRepository({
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
      _firestore.collection('companies').doc(_companyId).collection('quotations');

  @override
  Future<List<QuotationEntity>> getAll() async {
    final snapshot = await _collection.orderBy('createdAt', descending: true).get();
    return snapshot.docs
        .map((doc) => QuotationMapper.fromMap(_castMap(doc.data()), doc.id))
        .toList();
  }

  @override
  Future<QuotationEntity?> getById(QuotationId id) async {
    final doc = await _collection.doc(id.value).get();
    if (!doc.exists) return null;
    return QuotationMapper.fromMap(_castMap(doc.data()), doc.id);
  }

  @override
  Future<QuotationEntity> save(QuotationEntity quotation) async {
    final data = QuotationMapper.toMap(quotation);
    final docRef = _collection.doc(quotation.id.value);
    await docRef.set(data);
    final saved = await docRef.get();
    return QuotationMapper.fromMap(_castMap(saved.data()), saved.id);
  }

  @override
  Future<void> delete(QuotationId id) async {
    await _collection.doc(id.value).delete();
  }

  @override
  Stream<List<QuotationEntity>> watchAll() {
    return _collection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => QuotationMapper.fromMap(_castMap(doc.data()), doc.id))
            .toList());
  }

  @override
  Stream<QuotationEntity?> watchById(QuotationId id) {
    return _collection.doc(id.value).snapshots().map((doc) {
      if (!doc.exists) return null;
      return QuotationMapper.fromMap(_castMap(doc.data()), doc.id);
    });
  }

  @override
  Future<List<QuotationEntity>> getByOrderId(OrderId orderId) async {
    final snapshot = await _collection
        .where('orderId', isEqualTo: orderId.value)
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => QuotationMapper.fromMap(_castMap(doc.data()), doc.id))
        .toList();
  }

  @override
  Future<List<QuotationEntity>> getByStatus(QuotationStatus status) async {
    final snapshot = await _collection
        .where('status', isEqualTo: status.name)
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => QuotationMapper.fromMap(_castMap(doc.data()), doc.id))
        .toList();
  }

  @override
  Future<QuotationEntity?> getDraftByOrderId(OrderId orderId) async {
    final snapshot = await _collection
        .where('orderId', isEqualTo: orderId.value)
        .where('status', isEqualTo: 'draft')
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return null;
    return QuotationMapper.fromMap(
        _castMap(snapshot.docs.first.data()), snapshot.docs.first.id);
  }
}