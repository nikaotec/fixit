import 'dart:convert';
import 'package:http/http.dart' as http;

class OllamaService {
  final String baseUrl;
  final http.Client _client;

  OllamaService({
    String? baseUrl,
    http.Client? client,
  })  : baseUrl = baseUrl ?? 'http://109.123.240.215:11434',
        _client = client ?? http.Client();

  Future<OllamaResponse> generate({
    required String prompt,
    String model = 'llama3',
    int maxTokens = 500,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/api/generate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'model': model,
          'prompt': prompt,
          'stream': false,
          'options': {
            'num_predict': maxTokens,
          },
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return OllamaResponse(
          response: data['response'] ?? '',
          done: data['done'] ?? true,
        );
      } else {
        return OllamaResponse(
          response: '',
          done: true,
          error: 'API error: ${response.statusCode}',
        );
      }
    } catch (e) {
      return OllamaResponse(
        response: '',
        done: true,
        error: e.toString(),
      );
    }
  }

  Future<String> summarizeProblem({
    required String problemDescription,
    required String clientName,
    required String equipmentType,
  }) async {
    final prompt = '''
Você é um assistente técnico de campo. Resuma o problema do cliente de forma clara e concisa para o técnico entender antes de chegar ao local.

Cliente: $clientName
Equipamento: $equipmentType
Problema descrito: $problemDescription

Resuma em 2-3 frases curtas:
''';

    final result = await generate(prompt: prompt, maxTokens: 200);
    return result.error ?? result.response;
  }

  Future<List<String>> generateSuggestions({
    required String problemDescription,
    required String equipmentType,
    required List<String> pastIssues,
  }) async {
    final pastIssuesText = pastIssues.isNotEmpty
        ? 'Histórico de problemas anteriores:\n${pastIssues.map((i) => '- $i').join('\n')}'
        : 'Sem histórico disponível.';

    final prompt = '''
Você é um assistente técnico de campo. Com base no problema e histórico, sugira soluções possíveis para o técnico.

Equipamento: $equipmentType
Problema: $problemDescription

$pastIssuesText

Liste 3 soluções possíveis em formato de lista:
1. [Solução 1]
2. [Solução 2]
3. [Solução 3]
''';

    final result = await generate(prompt: prompt, maxTokens: 300);
    if (result.error != null) return [];

    final suggestions = <String>[];
    final lines = result.response.split('\n');
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty && (trimmed.startsWith('1.') || trimmed.startsWith('2.') || trimmed.startsWith('3.'))) {
        suggestions.add(trimmed.replaceFirst(RegExp(r'^\d+\.\s*'), '').trim());
      }
    }
    return suggestions;
  }

  void dispose() {
    _client.close();
  }
}

class OllamaResponse {
  final String response;
  final bool done;
  final String? error;

  OllamaResponse({
    required this.response,
    required this.done,
    this.error,
  });

  bool get hasError => error != null;
  bool get isEmpty => response.isEmpty;
}