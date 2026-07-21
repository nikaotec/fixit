import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fixit/models/order_event.dart';
import 'package:fixit/services/tracking_link_service.dart';

class TrackingRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  TrackingRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String get _companyId {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Usuário não autenticado');
    return user.uid;
  }

  CollectionReference get _trackingLinks =>
      _firestore.collection('companies').doc(_companyId).collection('trackingLinks');

  CollectionReference get _orderEvents =>
      _firestore.collection('companies').doc(_companyId).collection('orderEvents');

  Future<void> createTrackingLink(TrackingLink link) async {
    await _trackingLinks.doc(link.orderId).set(link.toMap());
  }

  Future<TrackingLink?> getTrackingLink(String orderId) async {
    final doc = await _trackingLinks.doc(orderId).get();

    if (!doc.exists) return null;

    final data = doc.data() as Map<String, dynamic>;
    return TrackingLink.fromMap(data, orderId);
  }

  Future<void> invalidateTrackingLink(String orderId) async {
    await _trackingLinks.doc(orderId).update({
      'isActive': false,
    });
  }

  Future<List<OrderEvent>> getOrderHistory(String orderId) async {
    final snapshot = await _orderEvents
        .where('orderId', isEqualTo: orderId)
        .orderBy('timestamp', descending: false)
        .get();

    return snapshot.docs
        .map((doc) => OrderEvent.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  Stream<TrackingLink?> watchTrackingLink(String orderId) {
    return _trackingLinks.doc(orderId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return TrackingLink.fromMap(doc.data() as Map<String, dynamic>, orderId);
    });
  }

  Future<LocationUpdate?> getLastLocation(String orderId) async {
    return null;
  }

  Future<void> saveLocationUpdate(String orderId, LocationUpdate update) async {
  }
}

class LocationUpdate {
  final String orderId;
  final double lat;
  final double lng;
  final int? etaMinutes;
  final DateTime timestamp;
  final String status;

  LocationUpdate({
    required this.orderId,
    required this.lat,
    required this.lng,
    this.etaMinutes,
    required this.timestamp,
    required this.status,
  });

  factory LocationUpdate.fromJson(Map<String, dynamic> json) {
    return LocationUpdate(
      orderId: json['orderId'] ?? '',
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      etaMinutes: json['eta'] as int?,
      timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp'] as int),
      status: json['status'] ?? 'unknown',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'lat': lat,
      'lng': lng,
      'eta': etaMinutes,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'status': status,
    };
  }
}