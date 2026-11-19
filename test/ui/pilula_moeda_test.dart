import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/ui/kit/pilula_moeda.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';

Widget _embrulhar(Widget filho, {bool desabilitarAnimacoes = false}) {
  return MediaQuery(
    data: MediaQueryData(disableAnimations: desabilitarAnimacoes),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: filho),
    ),
  );
}

double _lerEscala(WidgetTester tester) {
  return tester
      .widget<Transform>(
        find.descendant(
          of: find.byType(PilulaMoeda),
          matching: find.byType(Transform),
        ),
      )
      .transform
      .getMaxScaleOnAxis();
}

void main() {
  group('PilulaMoeda', () {
    testWidgets('formata milhares com ponto', (tester) async {
      final casos = <int, String>{
        0: '0',
        42: '42',
        999: '999',
        1000: '1.000',
        1280: '1.280',
        1000000: '1.000.000',
      };

      for (final entrada in casos.entries) {
        await tester.pumpWidget(
          _embrulhar(
            PilulaMoeda(key: ValueKey(entrada.key), valor: entrada.key),
          ),
        );

        final texto = tester.widget<TextoContornado>(
          find.byType(TextoContornado),
        );
        expect(texto.texto, entrada.value);
        expect(find.text(entrada.value), findsWidgets);
      }

      expect(PilulaMoeda.formatarValor(-1280), '-1.280');
    });

    testWidgets(
      'aumentar o valor dispara pulo de escala e contagem ate assentar',
      (tester) async {
        var valor = 100;
        late void Function(VoidCallback fn) atualizar;

        await tester.pumpWidget(
          _embrulhar(
            StatefulBuilder(
              builder: (context, setState) {
                atualizar = setState;
                return PilulaMoeda(valor: valor);
              },
            ),
          ),
        );

        expect(
          tester.widget<TextoContornado>(find.byType(TextoContornado)).texto,
          '100',
        );
        expect(_lerEscala(tester), closeTo(1.0, 0.001));

        atualizar(() => valor = 200);
        await tester.pump();

        // Metade de Tempos.puloMoeda: escala atinge o pico 1.15 e contagem
        // esta entre 100 e 200.
        await tester.pump(Tempos.puloMoeda ~/ 2);
        expect(_lerEscala(tester), closeTo(1.15, 0.01));

        final textoMeio = tester
            .widget<TextoContornado>(find.byType(TextoContornado))
            .texto;
        final numeroMeio = int.parse(textoMeio);
        expect(numeroMeio, greaterThan(100));
        expect(numeroMeio, lessThan(200));

        await tester.pumpAndSettle();

        expect(
          tester.widget<TextoContornado>(find.byType(TextoContornado)).texto,
          '200',
        );
        expect(_lerEscala(tester), closeTo(1.0, 0.001));
      },
    );

    testWidgets('aumentos consecutivos no meio da animacao assentam no final', (
      tester,
    ) async {
      var valor = 100;
      late void Function(VoidCallback fn) atualizar;

      await tester.pumpWidget(
        _embrulhar(
          StatefulBuilder(
            builder: (context, setState) {
              atualizar = setState;
              return PilulaMoeda(valor: valor);
            },
          ),
        ),
      );

      atualizar(() => valor = 200);
      await tester.pump();
      await tester.pump(Tempos.puloMoeda ~/ 2);

      atualizar(() => valor = 300);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextoContornado>(find.byType(TextoContornado)).texto,
        '300',
      );
      expect(_lerEscala(tester), closeTo(1.0, 0.001));
    });

    testWidgets('diminuir o valor atualiza direto sem pular', (tester) async {
      var valor = 250;
      late void Function(VoidCallback fn) atualizar;

      await tester.pumpWidget(
        _embrulhar(
          StatefulBuilder(
            builder: (context, setState) {
              atualizar = setState;
              return PilulaMoeda(valor: valor);
            },
          ),
        ),
      );

      atualizar(() => valor = 80);
      await tester.pump();
      await tester.pump(Tempos.puloMoeda ~/ 2);

      expect(
        tester.widget<TextoContornado>(find.byType(TextoContornado)).texto,
        '80',
      );
      expect(_lerEscala(tester), closeTo(1.0, 0.001));

      await tester.pumpAndSettle();
      expect(
        tester.widget<TextoContornado>(find.byType(TextoContornado)).texto,
        '80',
      );
    });

    testWidgets('anexa GlobalKey ao render box e expoe semantica correta', (
      tester,
    ) async {
      final handleSemantica = tester.ensureSemantics();
      try {
        final chaveAlvo = GlobalKey();
        await tester.pumpWidget(
          _embrulhar(PilulaMoeda(valor: 1280, chaveAlvo: chaveAlvo)),
        );

        final renderObject = chaveAlvo.currentContext?.findRenderObject();
        expect(renderObject, isA<RenderBox>());
        final box = renderObject! as RenderBox;
        expect(box.hasSize, isTrue);
        expect(box.size.width, greaterThan(0));
        expect(box.size.height, greaterThan(0));

        final centro = PilulaMoeda.centroDoAlvo(chaveAlvo);
        expect(centro, isNotNull);

        final semantica = tester.getSemantics(find.byType(PilulaMoeda));
        expect(semantica.label, 'Ouro: 1.280');

        final chaveEstado = GlobalKey<PilulaMoedaState>();
        await tester.pumpWidget(
          _embrulhar(PilulaMoeda(key: chaveEstado, valor: 0)),
        );
        expect(chaveEstado.currentState?.centroAlvoGlobal(), isNotNull);
        expect(tester.getSemantics(find.byType(PilulaMoeda)).label, 'Ouro: 0');
      } finally {
        handleSemantica.dispose();
      }
    });

    testWidgets('respeita reduzir movimento ao aumentar valor', (tester) async {
      var valor = 10;
      late void Function(VoidCallback fn) atualizar;

      await tester.pumpWidget(
        _embrulhar(
          StatefulBuilder(
            builder: (context, setState) {
              atualizar = setState;
              return PilulaMoeda(valor: valor);
            },
          ),
          desabilitarAnimacoes: true,
        ),
      );

      atualizar(() => valor = 50);
      await tester.pump();

      expect(
        tester.widget<TextoContornado>(find.byType(TextoContornado)).texto,
        '50',
      );
      expect(_lerEscala(tester), closeTo(1.0, 0.001));
    });
  });
}
