import '../models/order.dart';

/// Utilitário puro de validação de checklist instanciado.
/// Sem side effects — apenas recebe dados e retorna bool/erros.
class ChecklistValidator {
  ChecklistValidator._();

  /// Retorna true se todos os itens obrigatórios estiverem concluídos.
  static bool isComplete(List<ChecklistItemInstanciado> itens) {
    return itens
        .where((item) => item.obrigatorio)
        .every((item) => item.completed);
  }

  /// Retorna lista de descrições dos itens obrigatórios pendentes.
  static List<String> pendingRequired(List<ChecklistItemInstanciado> itens) {
    return itens
        .where((item) => item.obrigatorio && !item.completed)
        .map((item) => item.descricao)
        .toList();
  }

  /// Retorna true se todos os itens com foto obrigatória tiverem fotoUrl.
  static bool allRequiredPhotosUploaded(List<ChecklistItemInstanciado> itens) {
    return itens
        .where((item) => item.obrigatorioFoto)
        .every((item) => item.fotoUrl != null && item.fotoUrl!.isNotEmpty);
  }

  /// Validação completa: checklist OK + fotos OK.
  static ValidationResult validate(List<ChecklistItemInstanciado> itens) {
    final pending = pendingRequired(itens);
    final missingPhotos = itens
        .where(
          (i) => i.obrigatorioFoto && (i.fotoUrl == null || i.fotoUrl!.isEmpty),
        )
        .map((i) => i.descricao)
        .toList();

    return ValidationResult(
      isValid: pending.isEmpty && missingPhotos.isEmpty,
      pendingItems: pending,
      missingPhotos: missingPhotos,
    );
  }
}

class ValidationResult {
  final bool isValid;
  final List<String> pendingItems;
  final List<String> missingPhotos;

  ValidationResult({
    required this.isValid,
    required this.pendingItems,
    required this.missingPhotos,
  });

  String get errorMessage {
    final msgs = <String>[];
    if (pendingItems.isNotEmpty) {
      msgs.add('Itens pendentes: ${pendingItems.join(', ')}');
    }
    if (missingPhotos.isNotEmpty) {
      msgs.add('Fotos obrigatórias faltando: ${missingPhotos.join(', ')}');
    }
    return msgs.join('\n');
  }
}
