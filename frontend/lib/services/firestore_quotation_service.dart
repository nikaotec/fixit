import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/quotation_model.dart';
import 'firestore_helper.dart';

class FirestoreQuotationService {
  static Future<CollectionReference> _collection() =>
      FirestoreHelper.companyCollection('quotations');

  static Future<String> create(QuotationModel quotation) async {
    final coll = await _collection();
    final docRef = await coll.add(quotation.toMap());

    // Altera o objeto internamente para refletir o ID gerado
    quotation.id = docRef.id;
    return docRef.id;
  }

  static Future<void> update(String id, Map<String, dynamic> updates) async {
    final coll = await _collection();
    updates['updatedAt'] = DateTime.now().toIso8601String();
    await coll.doc(id).update(updates);
  }

  static Future<void> delete(String id) async {
    final coll = await _collection();
    await coll.doc(id).delete();
  }

  static Stream<List<QuotationModel>> streamByOrderId(String orderId) async* {
    final coll = await _collection();
    yield* coll
        .where('orderId', isEqualTo: orderId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => QuotationModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ),
              )
              .toList(),
        );
  }

  static Future<QuotationModel?> getById(String id) async {
    final coll = await _collection();
    final doc = await coll.doc(id).get();
    if (doc.exists && doc.data() != null) {
      return QuotationModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }
    return null;
  }

  static Future<void> approveQuotation(
    String quotationId,
    Uint8List signatureBytes,
  ) async {
    // 1. Upload signature to Firebase Storage
    final storagePath = 'quotations/signatures/$quotationId.png';
    print('[STORAGE] Uploading quotation signature: $storagePath');

    final ref = FirebaseStorage.instance.ref(storagePath);
    final uploadTask = ref.putData(
      signatureBytes,
      SettableMetadata(contentType: 'image/png'),
    );

    final snapshot = await uploadTask;
    if (snapshot.state != TaskState.success) {
      throw Exception(
        'Falha no upload da assinatura da cotação: ${snapshot.state}',
      );
    }

    // Attempt to get download URL with a small retry mechanism if needed
    // Usually it's immediate, but let's just use the direct call first
    String signatureUrl;
    try {
      signatureUrl = await ref.getDownloadURL();
    } catch (e) {
      await Future.delayed(const Duration(seconds: 1));
      signatureUrl = await ref.getDownloadURL();
    }

    // 2. Update Firestore with signatureUrl and status
    await update(quotationId, {
      'status': 'approved',
      'signatureUrl': signatureUrl,
      'approvedAt': DateTime.now().toIso8601String(),
    });
  }
}
