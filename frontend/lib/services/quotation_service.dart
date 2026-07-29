import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/quotation.dart';

class FirestoreQuotationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Obter a coleção de orçamentos para uma OS específica
  CollectionReference _getQuotationsRef(String orderId) {
    return _firestore
        .collection('service_orders')
        .doc(orderId)
        .collection('quotations');
  }

  // Criar ou atualizar um orçamento
  Future<void> saveQuotation(QuotationModel quotation) async {
    final docRef = _getQuotationsRef(quotation.orderId).doc(quotation.id);
    await docRef.set(
      quotation.copyWith(updatedAt: DateTime.now()).toMap(),
      SetOptions(merge: true),
    );
  }

  // Buscar todos os orçamentos de uma OS
  Stream<List<QuotationModel>> getQuotationsStream(String orderId) {
    return _getQuotationsRef(
      orderId,
    ).orderBy('createdAt', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return QuotationModel.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).toList();
    });
  }

  // Gerar link de afiliado inteligente (Mock para integração real depois)
  String generateAffiliateLink(String query) {
    final encodedQuery = Uri.encodeComponent(query);
    // Exemplo de link de afiliado Amazon/Mercado Livre
    return 'https://lista.mercadolivre.com.br/$encodedQuery#codigo_afiliado=FIXIT123';
  }

  // Atualizar status do orçamento
  Future<void> updateQuotationStatus(
    String orderId,
    String quotationId,
    QuotationStatus status, {
    String? signatureUrl,
  }) async {
    final docRef = _getQuotationsRef(orderId).doc(quotationId);
    final data = <String, dynamic>{
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (signatureUrl != null) {
      data['customerSignatureUrl'] = signatureUrl;
    }
    await docRef.update(data);
  }
}
