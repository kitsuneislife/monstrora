import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final plataforma in [TargetPlatform.android, TargetPlatform.linux]) {
    testWidgets(
      'transição de tela não pinta o papel claro atrás ($plataforma)',
      (tester) async {
        debugDefaultTargetPlatformOverride = plataforma;
        final navegador = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navegador,
            theme: criarTemaMasmorra(),
            home: const Scaffold(body: Text('A')),
          ),
        );

        navegador.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('B')),
          ),
        );
        // Confere vários quadros no meio da animação de entrada.
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 40));
          final cores = tester
              .widgetList<ColoredBox>(find.byType(ColoredBox))
              .map((caixa) => caixa.color);
          expect(cores, isNot(contains(Papel.paper)));
        }
        await tester.pumpAndSettle();
        debugDefaultTargetPlatformOverride = null;
      },
    );
  }
}
