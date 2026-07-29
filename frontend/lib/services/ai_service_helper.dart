import 'package:fixit/core/di/injection.dart';
import 'package:fixit/data/repositories/ai_summary_repository.dart';
import 'package:fixit/services/ollama_service.dart';

class AIServiceHelper {
  final OllamaService _ollamaService;
  final AISummaryRepository _repository;

  AIServiceHelper({
    OllamaService? ollamaService,
    AISummaryRepository? repository,
  })  : _ollamaService = ollamaService ?? getIt<OllamaService>(),
        _repository = repository ?? getIt<AISummaryRepository>();

  Future<AISummary?> generateSummaryForOrder({
    required String orderId,
    required String clientId,
    required String clientName,
    required String equipmentType,
    required String problemDescription,
    List<String>? pastIssues,
  }) async {
    try {
      final summaryText = await _ollamaService.summarizeProblem(
        problemDescription: problemDescription,
        clientName: clientName,
        equipmentType: equipmentType,
      );

      final suggestions = await _ollamaService.generateSuggestions(
        problemDescription: problemDescription,
        equipmentType: equipmentType,
        pastIssues: pastIssues ?? [],
      );

      final summary = AISummary(
        orderId: orderId,
        clientId: clientId,
        clientName: clientName,
        equipmentType: equipmentType,
        summary: summaryText,
        suggestions: suggestions,
        createdAt: DateTime.now(),
        status: 'generated',
      );

      await _repository.save(summary);
      return summary;
    } catch (e) {
      print('Error generating AI summary: $e');
      return null;
    }
  }

  Future<AISummary?> getSummaryForOrder(String orderId) async {
    return _repository.getByOrderId(orderId);
  }

  Future<void> acceptSummary(String orderId) async {
    final summary = await _repository.getByOrderId(orderId);
    if (summary != null) {
      await _repository.save(summary.copyWith(status: 'accepted', updatedAt: DateTime.now()));
    }
  }

  Future<void> rejectSummary(String orderId) async {
    final summary = await _repository.getByOrderId(orderId);
    if (summary != null) {
      await _repository.save(summary.copyWith(status: 'rejected', updatedAt: DateTime.now()));
    }
  }

  Future<void> editSummary(String orderId, String newSummary) async {
    final summary = await _repository.getByOrderId(orderId);
    if (summary != null) {
      await _repository.save(summary.copyWith(
        summary: newSummary,
        status: 'edited',
        updatedAt: DateTime.now(),
      ));
    }
  }
}