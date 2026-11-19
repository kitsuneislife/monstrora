import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/ui/kit/fita.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/kit/toast.dart';

Widget _envolverSemOverlay(Widget child) {
  return MediaQuery(
    data: const MediaQueryData(),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: child),
    ),
  );
}

Widget _envolverComOverlay({
  required Widget Function(BuildContext context) builder,
}) {
  return MediaQuery(
    data: const MediaQueryData(),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Overlay(
        initialEntries: [
          OverlayEntry(builder: (context) => Center(child: builder(context))),
        ],
      ),
    ),
  );
}

Finder _textoContornado(String texto) {
  return find.byWidgetPredicate(
    (widget) => widget is TextoContornado && widget.texto == texto,
  );
}

void main() {
  group('Fita', () {
    testWidgets('renderiza texto contornado com matiz e recorte em V', (
      tester,
    ) async {
      await tester.pumpWidget(
        _envolverSemOverlay(const Fita('Lendário', matiz: Matizes.gold)),
      );

      expect(_textoContornado('Lendário'), findsOneWidget);
      expect(find.text('Lendário'), findsNWidgets(2));

      final texto = tester.widget<TextoContornado>(
        find.byType(TextoContornado),
      );
      expect(texto.contorno, Matizes.gold.edge);
      expect(texto.tamanho, 16);

      final clipPath = tester.widget<ClipPath>(find.byType(ClipPath));
      final clipper = clipPath.clipper;
      expect(clipper, isNotNull);

      final caminho = clipper!.getClip(const Size(140, 36));
      expect(caminho.contains(const Offset(70, 18)), isTrue);
      // Ponta esquerda recortada para dentro deixa o centro-esquerdo fora do caminho.
      expect(caminho.contains(const Offset(2, 18)), isFalse);
      // Ponta direita recortada para dentro deixa o centro-direito fora do caminho.
      expect(caminho.contains(const Offset(138, 18)), isFalse);
    });
  });

  group('Selo', () {
    testWidgets('renderiza texto contornado sem ícone', (tester) async {
      await tester.pumpWidget(
        _envolverSemOverlay(const Selo('fraca a fogo', matiz: Matizes.orange)),
      );

      expect(_textoContornado('fraca a fogo'), findsOneWidget);
      expect(find.text('fraca a fogo'), findsNWidgets(2));

      final texto = tester.widget<TextoContornado>(
        find.byType(TextoContornado),
      );
      expect(texto.contorno, Matizes.orange.edge);
    });

    testWidgets('renderiza texto contornado com ícone opcional', (
      tester,
    ) async {
      await tester.pumpWidget(
        _envolverSemOverlay(
          const Selo(
            'atordoar',
            matiz: Matizes.purple,
            icone: SizedBox(key: Key('selo-icone'), width: 14, height: 14),
          ),
        ),
      );

      expect(_textoContornado('atordoar'), findsOneWidget);
      expect(find.text('atordoar'), findsNWidgets(2));
      expect(find.byKey(const Key('selo-icone')), findsOneWidget);

      final texto = tester.widget<TextoContornado>(
        find.byType(TextoContornado),
      );
      expect(texto.contorno, Matizes.purple.edge);
    });
  });

  group('mostrarToast', () {
    testWidgets(
      'aparece com pop, sombra difusa e some após Tempos.toastVisivel',
      (tester) async {
        late BuildContext contextoOverlay;

        await tester.pumpWidget(
          _envolverComOverlay(
            builder: (context) {
              contextoOverlay = context;
              return const SizedBox(width: 100, height: 100);
            },
          ),
        );

        mostrarToast(contextoOverlay, 'Item equipado', matiz: Matizes.green);
        await tester.pump();

        final transicao = tester.widget<ScaleTransition>(
          find.byType(ScaleTransition),
        );
        expect(transicao.scale.value, closeTo(0.0, 0.01));

        await tester.pump(Tempos.pop);
        expect(transicao.scale.value, closeTo(1.0, 0.01));
        expect(_textoContornado('Item equipado'), findsOneWidget);

        final texto = tester.widget<TextoContornado>(
          find.byType(TextoContornado),
        );
        expect(texto.contorno, Matizes.green.edge);

        final container = tester.widget<Container>(
          find.ancestor(
            of: _textoContornado('Item equipado'),
            matching: find.byType(Container),
          ),
        );
        final decoracao = container.decoration! as BoxDecoration;
        expect(decoracao.boxShadow, hasLength(1));
        expect(decoracao.boxShadow!.first.color, CoresJogo.sombraDifusa);

        // Ainda visível antes de completar Tempos.toastVisivel (220ms + 1500ms < 2000ms).
        await tester.pump(const Duration(milliseconds: 1500));
        expect(_textoContornado('Item equipado'), findsOneWidget);

        // Completa os 2s de Tempos.toastVisivel e remove o OverlayEntry.
        await tester.pump(const Duration(milliseconds: 280));
        await tester.pump();

        expect(_textoContornado('Item equipado'), findsNothing);
      },
    );

    testWidgets(
      'substitui toast anterior em chamadas rápidas sem vazar timer',
      (tester) async {
        late BuildContext contextoOverlay;

        await tester.pumpWidget(
          _envolverComOverlay(
            builder: (context) {
              contextoOverlay = context;
              return const SizedBox(width: 100, height: 100);
            },
          ),
        );

        mostrarToast(contextoOverlay, 'Primeiro');
        mostrarToast(contextoOverlay, 'Segundo');
        await tester.pump();
        await tester.pump(Tempos.pop);

        expect(_textoContornado('Primeiro'), findsNothing);
        expect(_textoContornado('Segundo'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 500));
        mostrarToast(contextoOverlay, 'Terceiro');
        await tester.pump();
        await tester.pump(Tempos.pop);

        expect(_textoContornado('Segundo'), findsNothing);
        expect(_textoContornado('Terceiro'), findsOneWidget);

        await tester.pump(Tempos.toastVisivel);
        await tester.pump();

        expect(_textoContornado('Terceiro'), findsNothing);
      },
    );

    testWidgets('desmontar Overlay antes do tempo não vaza timer nem falha', (
      tester,
    ) async {
      late BuildContext contextoOverlay;

      await tester.pumpWidget(
        _envolverComOverlay(
          builder: (context) {
            contextoOverlay = context;
            return const SizedBox(width: 100, height: 100);
          },
        ),
      );

      mostrarToast(contextoOverlay, 'Descartado cedo');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(_textoContornado('Descartado cedo'), findsOneWidget);

      await tester.pumpWidget(_envolverSemOverlay(const SizedBox()));
      await tester.pump(Tempos.toastVisivel);

      expect(_textoContornado('Descartado cedo'), findsNothing);
    });

    testWidgets('ignora chamada com segurança quando não há Overlay', (
      tester,
    ) async {
      late BuildContext contextoSemOverlay;

      await tester.pumpWidget(
        _envolverSemOverlay(
          Builder(
            builder: (context) {
              contextoSemOverlay = context;
              return const SizedBox();
            },
          ),
        ),
      );

      mostrarToast(contextoSemOverlay, 'Sem overlay');
      await tester.pump(Tempos.toastVisivel);

      expect(_textoContornado('Sem overlay'), findsNothing);
    });
  });
}
