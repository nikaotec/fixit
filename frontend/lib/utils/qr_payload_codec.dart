import 'dart:convert';
import 'package:encrypt/encrypt.dart' as enc;

/// Codec para payload do QR Code offline.
///
/// Codifica {id, nome, empresaId} com AES-256 para que o app
/// identifique o ativo mesmo sem conexão.
class QrPayloadCodec {
  // Chave de 32 chars (256-bit). Em produção, usar variável de ambiente.
  static const String _keyStr = 'FixitQrKey2025!!FixitQrKey2025!!';

  static final enc.Key _key = enc.Key.fromUtf8(_keyStr);
  static final enc.IV _iv = enc.IV.fromUtf8('FixitIV16chars!!');
  static final enc.Encrypter _encrypter = enc.Encrypter(enc.AES(_key));

  QrPayloadCodec._();

  /// Encoda dados do equipamento em string AES → base64.
  static String encode({
    required String id,
    required String nome,
    required String empresaId,
  }) {
    final json = jsonEncode({'id': id, 'nome': nome, 'empresaId': empresaId});
    final encrypted = _encrypter.encrypt(json, iv: _iv);
    return encrypted.base64;
  }

  /// Decoda string base64 → mapa {id, nome, empresaId}.
  /// Retorna null se o payload for inválido ou não criptografado.
  static Map<String, String>? decode(String raw) {
    try {
      final encrypted = enc.Encrypted.fromBase64(raw);
      final decrypted = _encrypter.decrypt(encrypted, iv: _iv);
      final map = jsonDecode(decrypted) as Map<String, dynamic>;
      return {
        'id': map['id']?.toString() ?? '',
        'nome': map['nome']?.toString() ?? '',
        'empresaId': map['empresaId']?.toString() ?? '',
      };
    } catch (_) {
      // Payload legado (plain text ou hash simples) — retorna null
      return null;
    }
  }

  /// Tenta decodificar. Se falhar, assume que 'raw' é um ID legado.
  static String extractId(String raw) {
    final decoded = decode(raw);
    return decoded?['id'] ?? raw;
  }
}
