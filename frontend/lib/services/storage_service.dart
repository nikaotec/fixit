import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:uuid/uuid.dart';
import 'firestore_helper.dart';

/// Serviço de upload de mídia para o Firebase Storage.
/// Comprime a imagem antes de fazer upload para reduzir dados e tempo.
class StorageService {
  static final _storage = FirebaseStorage.instance;
  static final _uuid = Uuid();

  StorageService._();

  /// Comprime e faz upload de uma foto de checklist.
  ///
  /// Retorna a URL pública de download.
  /// Path: companies/{cid}/orders/{orderId}/checklist/{itemId}/{uuid}.jpg
  static Future<String> uploadChecklistPhoto({
    required File file,
    required String orderId,
    required String itemId,
  }) async {
    final companyId = await FirestoreHelper.getCompanyId();
    final uid = FirestoreHelper.uid;
    final fileId = _uuid.v4();

    final compressed = await _compress(file);

    final ref = _storage.ref(
      'companies/$companyId/orders/$orderId/checklist/$itemId/$fileId.jpg',
    );

    final metadata = SettableMetadata(
      contentType: 'image/jpeg',
      customMetadata: {'uploadedBy': uid, 'orderId': orderId},
    );

    await ref.putData(compressed, metadata);
    return await ref.getDownloadURL();
  }

  /// Faz upload de imagem de equipamento.
  /// Path: companies/{cid}/equipamentos/{equipId}/{uuid}.jpg
  static Future<String> uploadEquipmentPhoto({
    required File file,
    required String equipamentoId,
  }) async {
    final companyId = await FirestoreHelper.getCompanyId();
    final fileId = _uuid.v4();

    final compressed = await _compress(file);

    final ref = _storage.ref(
      'companies/$companyId/equipamentos/$equipamentoId/$fileId.jpg',
    );

    await ref.putData(compressed, SettableMetadata(contentType: 'image/jpeg'));
    return await ref.getDownloadURL();
  }

  /// Deleta um arquivo pelo URL de download.
  static Future<void> deleteByUrl(String url) async {
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (_) {
      // Ignora erro se arquivo não existe
    }
  }

  // Compressão: reduz para no máximo 800px e qualidade 75
  static Future<Uint8List> _compress(File file) async {
    final result = await FlutterImageCompress.compressWithFile(
      file.absolute.path,
      minWidth: 800,
      minHeight: 800,
      quality: 75,
      format: CompressFormat.jpeg,
    );
    return result ?? await file.readAsBytes();
  }
}
