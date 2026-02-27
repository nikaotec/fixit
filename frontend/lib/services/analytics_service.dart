import 'package:firebase_analytics/firebase_analytics.dart';

class AnalyticsService {
  static final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  static Future<void> logVoiceDictationUsed({required String context}) async {
    await _analytics.logEvent(
      name: 'voice_dictation_used',
      parameters: {'context': context},
    );
  }

  static Future<void> logKeyboardInputUsed({required String context}) async {
    await _analytics.logEvent(
      name: 'keyboard_input_used',
      parameters: {'context': context},
    );
  }

  static Future<void> logExecutionFinalized({
    required bool withSignature,
  }) async {
    await _analytics.logEvent(
      name: 'execution_finalized',
      parameters: {'with_signature': withSignature},
    );
  }
}
