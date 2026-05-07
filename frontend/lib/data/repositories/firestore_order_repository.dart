import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fixit/domain/domain.dart';
import 'package:fixit/data/mappers/order_mapper.dart';

Map<String, dynamic> _castMap(Object? data) {
  if (data is Map<String, dynamic>) return data;
  return Map<String, dynamic>.from(data as Map);
}

class FirestoreOrderRepository implements OrderRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreOrderRepository({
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
      _firestore.collection('companies').doc(_companyId).collection('serviceOrders');

  @override
  Future<List<OrderEntity>> getAll() async {
    final snapshot = await _collection.orderBy('dataCriacao', descending: true).get();
    return snapshot.docs.map((doc) => OrderMapper.fromMap(_castMap(doc.data()), doc.id)).toList();
  }

  @override
  Future<OrderEntity?> getById(OrderId id) async {
    final doc = await _collection.doc(id.value).get();
    if (!doc.exists) return null;
    return OrderMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  @override
  Future<OrderEntity> save(OrderEntity order) async {
    final data = OrderMapper.toMap(order);
    final docRef = _collection.doc(order.id.value);
    await docRef.set(data);
    final saved = await docRef.get();
    return OrderMapper.fromMap(saved.data() as Map<String, dynamic>, saved.id);
  }

  @override
  Future<void> delete(OrderId id) async {
    await _collection.doc(id.value).delete();
  }

  @override
  Stream<List<OrderEntity>> watchAll() {
    return _collection
        .orderBy('dataCriacao', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => OrderMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }

  @override
  Stream<OrderEntity?> watchById(OrderId id) {
    return _collection.doc(id.value).snapshots().map((doc) {
      if (!doc.exists) return null;
      return OrderMapper.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    });
  }
}