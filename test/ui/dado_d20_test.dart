import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/ui/jogo/dado_d20.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';

Widget _envelopar(Widget child, {bool disableAnimations = false}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Center(child: child),
    ),
  );
}

void main() {
  group('DadoD20', () {
    testWidgets('renderiza ícone d20, texto e animação girando sem erros', (
      tester,
    ) async {
      await tester.pumpWidget(_envelopar(const DadoD20()));

      expect(find.byType(Icone), findsOneWidget);
      final icone = tester.widget<Icone>(find.byType(Icone));
      expect(icone.nome, NomeIcone.d20);
      expect(
        find.byWidgetPredicate(
          (w) => w is TextoContornado && w.texto == 'O destino decide…',
        ),
        findsOneWidget,
      );

      await tester.pump(Tempos.pop);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'respeita disableAnimations mantendo semântica e visual estável',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            _envelopar(const DadoD20(), disableAnimations: true),
          );

          expect(find.bySemanticsLabel('O destino decide'), findsOneWidget);
          await tester.pump(Tempos.dadoMinimo);
          expect(tester.takeException(), isNull);
        } finally {
          handle.dispose();
        }
      },
    );
  });
}
