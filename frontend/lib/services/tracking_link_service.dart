import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ulid/ulid.dart';
import 'firestore_helper.dart';

class TrackingLinkService {
  final FirebaseFirestore _firestore;

  static const String _baseUrl = 'https://fixit.app/track';
  static const Duration _expirationTime = Duration(hours: 24);

  TrackingLinkService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<CollectionReference> _collection() async {
    final companyId = await FirestoreHelper.getCompanyId();
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('trackingLinks');
  }

  Future<TrackingLink> generateTrackingLink(String orderId) async {
    final col = await _collection();
    final existingLink = await col.doc(orderId).get();

    if (existingLink.exists) {
      final data = existingLink.data() as Map<String, dynamic>;
      final link = TrackingLink.fromMap(data, orderId);

      if (link.isActive && !link.isExpired) {
        return link;
      }
    }

    final hash = Ulid().toString();
    final now = DateTime.now();
    final expiresAt = now.add(_expirationTime);

    final link = TrackingLink(
      orderId: orderId,
      hash: hash,
      createdAt: now,
      expiresAt: expiresAt,
      isActive: true,
    );

    await col.doc(orderId).set(link.toMap());

    return link;
  }

  Future<TrackingLink?> getTrackingLink(String orderId) async {
    final col = await _collection();
    final doc = await col.doc(orderId).get();

    if (!doc.exists) return null;

    final data = doc.data() as Map<String, dynamic>;
    return TrackingLink.fromMap(data, orderId);
  }

  Future<bool> validateTrackingLink(String orderId, String hash) async {
    final link = await getTrackingLink(orderId);

    if (link == null) return false;

    if (link.hash != hash) return false;
    if (!link.isActive) return false;
    if (link.isExpired) return false;

    return true;
  }

  Future<void> invalidateLink(String orderId) async {
    final col = await _collection();
    await col.doc(orderId).update({'isActive': false});
  }

  Future<void> extendExpiration(String orderId, {Duration? duration}) async {
    final col = await _collection();
    final newExpiration = DateTime.now().add(duration ?? _expirationTime);
    await col.doc(orderId).update({
      'expiresAt': newExpiration.toIso8601String(),
    });
  }

  String buildTrackingUrl(String orderId, String hash) {
    return '$_baseUrl/$orderId/$hash';
  }
}

class TrackingLink {
  final String orderId;
  final String hash;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool isActive;

  TrackingLink({
    required this.orderId,
    required this.hash,
    required this.createdAt,
    required this.expiresAt,
    required this.isActive,
  });

  factory TrackingLink.fromMap(Map<String, dynamic> data, String orderId) {
    return TrackingLink(
      orderId: orderId,
      hash: data['hash'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiresAt: (data['expiresAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: data['isActive'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'hash': hash,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'isActive': isActive,
    };
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  TrackingLink copyWith({
    String? orderId,
    String? hash,
    DateTime? createdAt,
    DateTime? expiresAt,
    bool? isActive,
  }) {
    return TrackingLink(
      orderId: orderId ?? this.orderId,
      hash: hash ?? this.hash,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      isActive: isActive ?? this.isActive,
    );
  }
}
