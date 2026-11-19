import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:material_ui/material_ui.dart';

Widget _envelopar(Widget child, {double textScale = 1.0}) {
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 800),
      textScaler: TextScaler.linear(textScale),
    ),
    child: Directionality(textDirection: TextDirection.ltr, child: child),
  );
}

void main() {
  group('Painel', () {
    testWidgets('renderiza sem título com estilo padrão de papel e tinta', (
      tester,
    ) async {
      late TextStyle estiloResolvido;

      await tester.pumpWidget(
        _envelopar(
          DefaultTextStyle(
            style: const TextStyle(color: CoresJogo.branco),
            child: Center(
              child: Painel(
                child: Builder(
                  builder: (context) {
                    estiloResolvido = DefaultTextStyle.of(context).style;
                    return const Text('Conteúdo do cartão');
                  },
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Conteúdo do cartão'), findsOneWidget);
      expect(estiloResolvido.color, CoresJogo.tinta);
      expect(estiloResolvido.fontFamily, Fontes.texto);

      final Container container = tester.widget<Container>(
        find.descendant(
          of: find.byType(Painel),
          matching: find.byType(Container),
        ),
      );
      expect(container.padding, const EdgeInsets.all(Espaco.s4));

      final BoxDecoration decoracao = container.decoration! as BoxDecoration;
      expect(decoracao.color, Papel.paper);
      expect(decoracao.borderRadius, BorderRadius.circular(Raios.lg));

      final Border borda = decoracao.border! as Border;
      expect(borda.top.color, Matizes.navy.edge);
      expect(borda.top.width, Contornos.md);
      expect(decoracao.boxShadow, isNotNull);
      expect(decoracao.boxShadow!.single.color, CoresJogo.sombraDifusa);
    });

    testWidgets('renderiza título opcional colorido por matiz e padding', (
      tester,
    ) async {
      await tester.pumpWidget(
        _envelopar(
          const Center(
            child: Painel(
              titulo: 'Oráculo da Masmorra',
              matizTitulo: Matizes.purple,
              padding: EdgeInsets.all(Espaco.s6),
              child: Text('Mensagem misteriosa'),
            ),
          ),
        ),
      );

      expect(find.text('Oráculo da Masmorra'), findsOneWidget);
      expect(find.text('Mensagem misteriosa'), findsOneWidget);

      final Text tituloWidget = tester.widget<Text>(
        find.text('Oráculo da Masmorra'),
      );
      expect(tituloWidget.style?.fontFamily, Fontes.display);
      expect(tituloWidget.style?.fontWeight, FontWeight.w700);
      expect(tituloWidget.style?.color, CoresJogo.branco);
      expect(tituloWidget.style?.shadows?.first.color, Matizes.purple.edge);

      final Container container = tester.widget<Container>(
        find.descendant(
          of: find.byType(Painel),
          matching: find.byType(Container),
        ),
      );
      expect(container.padding, const EdgeInsets.all(Espaco.s6));
    });

    testWidgets('limita escala de texto do cabeçalho em 1.3x', (tester) async {
      await tester.pumpWidget(
        _envelopar(
          const Center(
            child: Painel(titulo: 'Inventário', child: Text('Espada curta')),
          ),
          textScale: 2.0,
        ),
      );

      final Text tituloWidget = tester.widget<Text>(find.text('Inventário'));
      expect(tituloWidget.textScaler, const TextScaler.linear(1.3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('ignora cabeçalho quando título é vazio', (tester) async {
      await tester.pumpWidget(
        _envelopar(
          const Center(
            child: Painel(titulo: '', child: Text('Sem cabeçalho')),
          ),
        ),
      );

      expect(find.text('Sem cabeçalho'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(Painel),
          matching: find.byType(ClipRRect),
        ),
        findsNothing,
      );
    });
  });

  group('FundoMasmorra', () {
    testWidgets('renderiza gradiente noturno e textura cacheada sem child', (
      tester,
    ) async {
      await tester.pumpWidget(_envelopar(const FundoMasmorra()));

      final DecoratedBox fundoBox = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(FundoMasmorra),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final BoxDecoration decoracao = fundoBox.decoration as BoxDecoration;
      final LinearGradient gradiente = decoracao.gradient! as LinearGradient;
      expect(gradiente.colors, [CoresJogo.noiteTopo, CoresJogo.noiteBase]);

      final Finder customPaintFinder = find.descendant(
        of: find.byType(FundoMasmorra),
        matching: find.byType(CustomPaint),
      );
      expect(customPaintFinder, findsOneWidget);

      final CustomPaint pintura = tester.widget<CustomPaint>(customPaintFinder);
      expect(pintura.isComplex, isTrue);
      expect(pintura.willChange, isFalse);
      expect(pintura.painter!.shouldRepaint(pintura.painter!), isFalse);

      final Finder limiteFinder = find.descendant(
        of: find.byType(FundoMasmorra),
        matching: find.ancestor(
          of: customPaintFinder,
          matching: find.byType(RepaintBoundary),
        ),
      );
      expect(limiteFinder, findsOneWidget);
    });

    testWidgets('renderiza Painel com título sobre FundoMasmorra', (
      tester,
    ) async {
      await tester.pumpWidget(
        _envelopar(
          const FundoMasmorra(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(Espaco.s4),
                child: Painel(
                  titulo: 'Diário de Combate',
                  child: Text('Goblin apareceu na sala.'),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Diário de Combate'), findsOneWidget);
      expect(find.text('Goblin apareceu na sala.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('funciona dentro de lista com altura ilimitada', (
      tester,
    ) async {
      await tester.pumpWidget(
        _envelopar(
          ListView(
            children: const [
              FundoMasmorra(
                child: Padding(
                  padding: EdgeInsets.all(Espaco.s4),
                  child: Painel(child: Text('Item rolável')),
                ),
              ),
            ],
          ),
        ),
      );

      expect(find.text('Item rolável'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
