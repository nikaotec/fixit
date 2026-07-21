import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fixit/services/firestore_helper.dart';

class AISummaryRepository {
  final FirebaseFirestore _firestore;

  AISummaryRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<CollectionReference> _collection() async {
    final companyId = await FirestoreHelper.getCompanyId();
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('aiSummaries');
  }

  Future<AISummary?> getByOrderId(String orderId) async {
    final col = await _collection();
    final doc = await col.doc(orderId).get();
    if (!doc.exists) return null;
    return AISummary.fromMap(doc.data() as Map<String, dynamic>, orderId);
  }

  Future<void> save(AISummary summary) async {
    final col = await _collection();
    await col.doc(summary.orderId).set(summary.toMap());
  }

  Future<void> delete(String orderId) async {
    final col = await _collection();
    await col.doc(orderId).delete();
  }

  Future<List<AISummary>> getByClientId(String clientId) async {
    final col = await _collection();
    final snapshot = await col.where('clientId', isEqualTo: clientId).get();
    return snapshot.docs
        .map(
          (doc) =>
              AISummary.fromMap(doc.data() as Map<String, dynamic>, doc.id),
        )
        .toList();
  }

  Stream<AISummary?> watchByOrderId(String orderId) {
    // Note: This stream requires knowing companyId upfront.
    // For simplicity, we use a StreamController pattern.
    return Stream.fromFuture(_collection()).asyncExpand((col) {
      return col.doc(orderId).snapshots().map((doc) {
        if (!doc.exists) return null;
        return AISummary.fromMap(doc.data() as Map<String, dynamic>, orderId);
      });
    });
  }
}

class AISummary {
  final String orderId;
  final String clientId;
  final String clientName;
  final String equipmentType;
  final String summary;
  final List<String> suggestions;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String status;

  AISummary({
    required this.orderId,
    required this.clientId,
    required this.clientName,
    required this.equipmentType,
    required this.summary,
    required this.suggestions,
    required this.createdAt,
    this.updatedAt,
    this.status = 'pending',
  });

  factory AISummary.fromMap(Map<String, dynamic> data, String orderId) {
    return AISummary(
      orderId: orderId,
      clientId: data['clientId'] ?? '',
      clientName: data['clientName'] ?? '',
      equipmentType: data['equipmentType'] ?? '',
      summary: data['summary'] ?? '',
      suggestions: List<String>.from(data['suggestions'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      status: data['status'] ?? 'pending',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'clientId': clientId,
      'clientName': clientName,
      'equipmentType': equipmentType,
      'summary': summary,
      'suggestions': suggestions,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'status': status,
    };
  }

  AISummary copyWith({
    String? orderId,
    String? clientId,
    String? clientName,
    String? equipmentType,
    String? summary,
    List<String>? suggestions,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? status,
  }) {
    return AISummary(
      orderId: orderId ?? this.orderId,
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      equipmentType: equipmentType ?? this.equipmentType,
      summary: summary ?? this.summary,
      suggestions: suggestions ?? this.suggestions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      status: status ?? this.status,
    );
  }
}
