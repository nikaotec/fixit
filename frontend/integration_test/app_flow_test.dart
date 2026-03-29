import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:fixit/main.dart' as app;
import 'package:flutter/material.dart';

void main() {
  // Inicializa o binding responsável por interagir com o Emulador/Dispositivo real
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('E2E: Boot do app e verificação de UI inicial', (
    WidgetTester tester,
  ) async {
    // 1. Inicia o App
    app.main();

    // 2. Aguarda o término de todas as animações de carregamento (Splash, Firebase init)
    await tester.pumpAndSettle(const Duration(seconds: 5));

    // 3. Verificação Base: O MaterialApp do FixIt subiu corretamente?
    expect(find.byType(MaterialApp), findsOneWidget);

    // Como o app pode cair na tela de Login ou Dashboard (se já tiver cache/sessão ativa),
    // apenas atestamos que a rederinzação principal ocorreu sem quebrar.
    debugPrint("E2E Boot test passed no emulador!");
  });
}
