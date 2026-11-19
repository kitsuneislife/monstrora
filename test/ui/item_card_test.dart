import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:material_ui/material_ui.dart';

Widget _envolver(Widget child, {double largura = 360, double escalaTexto = 1}) {
  return MaterialApp(
    theme: criarTemaMasmorra(),
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(escalaTexto)),
      child: Center(
        child: SizedBox(width: largura, child: child),
      ),
    ),
  );
}

void main() {
  group('ItemCard', () {
    testWidgets(
      'exibe rotulo escrito em Selo e cor para todas as 5 raridades',
      (tester) async {
        final casos = <(Raridade, CorRaridade)>[
          (Raridade.comum, Raridades.comum),
          (Raridade.incomum, Raridades.incomum),
          (Raridade.raro, Raridades.raro),
          (Raridade.epico, Raridades.epico),
          (Raridade.lendario, Raridades.lendario),
        ];

        for (final (raridade, corEsperada) in casos) {
          for (final compacto in [false, true]) {
            await tester.pumpWidget(
              _envolver(
                ItemCard(
                  nome: 'Lâmina da Masmorra',
                  raridade: raridade,
                  slot: 'Arma',
                  bonus: '+3 ATQ',
                  descricao: 'Forjada nas profundezas.',
                  icone: NomeIcone.espada,
                  compacto: compacto,
                ),
              ),
            );

            final seloRaridade = find.byWidgetPredicate(
              (w) => w is Selo && w.texto == corEsperada.rotulo,
            );
            expect(
              seloRaridade,
              findsOneWidget,
              reason:
                  'Raridade ${corEsperada.rotulo} deve aparecer em Selo '
                  '(compacto=$compacto)',
            );
            expect(
              find.descendant(
                of: seloRaridade,
                matching: find.text(corEsperada.rotulo),
              ),
              findsWidgets,
            );

            final seloWidget = tester.widget<Selo>(seloRaridade);
            expect(seloWidget.matiz, corEsperada.matiz);

            final decoracoes = tester
                .widgetList<DecoratedBox>(find.byType(DecoratedBox))
                .map((box) => box.decoration)
                .whereType<BoxDecoration>()
                .toList();
            final bordas = decoracoes
                .where((dec) => dec.border is Border)
                .map((dec) => (dec.border! as Border).top.color);
            expect(bordas, contains(corEsperada.edge));
            expect(
              decoracoes.map((dec) => dec.color),
              contains(corEsperada.base),
            );
          }
        }
      },
    );

    testWidgets('exibe selos de slot, bonus e efeito opcional', (tester) async {
      await tester.pumpWidget(
        _envolver(
          const ItemCard(
            nome: 'Escudo de Carvalho',
            raridade: Raridade.incomum,
            slot: 'Armadura',
            bonus: '+2 DEF',
            descricao: 'Protege contra golpes leves.',
            icone: NomeIcone.escudo,
          ),
        ),
      );

      expect(find.byType(Selo), findsNWidgets(3));
      expect(
        find.descendant(of: find.byType(Selo), matching: find.text('Armadura')),
        findsWidgets,
      );
      expect(
        find.descendant(of: find.byType(Selo), matching: find.text('+2 DEF')),
        findsWidgets,
      );

      await tester.pumpWidget(
        _envolver(
          const ItemCard(
            nome: 'Cajado Solar',
            raridade: Raridade.lendario,
            slot: 'Arma',
            bonus: '+8 ATQ',
            efeito: 'Queima 25%',
            descricao: 'Invoca chamas antigas a cada golpe.',
            icone: NomeIcone.cajado,
          ),
        ),
      );

      expect(find.byType(Selo), findsNWidgets(4));
      expect(
        find.descendant(
          of: find.byType(Selo),
          matching: find.text('Queima 25%'),
        ),
        findsWidgets,
      );
    });

    testWidgets('usa Fredoka no titulo e Figtree na descricao com clamp 1.3x', (
      tester,
    ) async {
      await tester.pumpWidget(
        _envolver(
          const ItemCard(
            nome: 'Amuleto Antigo',
            raridade: Raridade.raro,
            slot: 'Amuleto',
            bonus: '+6 PV',
            descricao: 'Pulsa com luz azulada.',
            icone: NomeIcone.amuleto,
          ),
          escalaTexto: 1.6,
        ),
      );

      final titulo = tester.widget<Text>(find.text('Amuleto Antigo'));
      expect(titulo.style?.fontFamily, Fontes.display);
      expect(titulo.style?.color, CoresJogo.tinta);
      expect(titulo.textScaler, const TextScaler.linear(1.3));

      final descricao = tester.widget<Text>(
        find.text('Pulsa com luz azulada.'),
      );
      expect(descricao.style?.fontFamily, Fontes.texto);
      expect(descricao.style?.color, CoresJogo.tinta);
      expect(descricao.textScaler, const TextScaler.linear(1.3));
    });

    testWidgets('suporta iconeWidget customizado e modo compacto menor', (
      tester,
    ) async {
      const descricaoLonga =
          'Um anel antigo encontrado nas câmaras submersas que amplia a força '
          'do portador durante longas expedições.';

      await tester.pumpWidget(
        _envolver(
          const ItemCard(
            nome: 'Anel das Profundezas',
            raridade: Raridade.epico,
            slot: 'Amuleto',
            bonus: '+10 PV',
            efeito: 'Roubo de vida',
            descricao: descricaoLonga,
            icone: NomeIcone.anel,
            compacto: false,
          ),
          largura: 300,
        ),
      );
      final alturaCompleta = tester.getSize(find.byType(ItemCard)).height;

      await tester.pumpWidget(
        _envolver(
          const ItemCard(
            nome: 'Anel das Profundezas',
            raridade: Raridade.epico,
            slot: 'Amuleto',
            bonus: '+10 PV',
            efeito: 'Roubo de vida',
            descricao: descricaoLonga,
            iconeWidget: Text('ICN', key: Key('icone-custom')),
            compacto: true,
          ),
          largura: 300,
        ),
      );
      final alturaCompacta = tester.getSize(find.byType(ItemCard)).height;

      expect(find.byKey(const Key('icone-custom')), findsOneWidget);
      expect(find.byType(Icone), findsNothing);
      expect(alturaCompacta, lessThan(alturaCompleta));
      expect(find.byType(Selo), findsNWidgets(4));
      expect(
        tester.widget<Text>(find.text(descricaoLonga)).maxLines,
        equals(2),
      );
    });

    testWidgets(
      'expoe toque minimo, chama onTap e sinaliza selecionado na semantica',
      (tester) async {
        var toques = 0;
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          _envolver(
            ItemCard(
              nome: 'Adaga Sombria',
              raridade: Raridade.raro,
              slot: 'Arma',
              bonus: '+4 ATQ',
              descricao: 'Leve e precisa.',
              icone: NomeIcone.adaga,
              selecionado: false,
              onTap: () => toques++,
            ),
          ),
        );

        final tamanho = tester.getSize(find.byType(ItemCard));
        expect(tamanho.width, greaterThanOrEqualTo(Espaco.toqueMin));
        expect(tamanho.height, greaterThanOrEqualTo(Espaco.toqueMin));

        final semanticaInicial = tester.getSemantics(find.byType(ItemCard));
        expect(
          semanticaInicial,
          matchesSemantics(
            label: 'Adaga Sombria, Raro, Arma, +4 ATQ, Leve e precisa.',
            isButton: true,
            hasSelectedState: true,
            isSelected: false,
            hasTapAction: true,
          ),
        );

        Iterable<BoxDecoration> acharAnelSelecao() => tester
            .widgetList<DecoratedBox>(find.byType(DecoratedBox))
            .map((box) => box.decoration)
            .whereType<BoxDecoration>()
            .where((dec) => dec.border is Border)
            .where(
              (dec) =>
                  (dec.border! as Border).top.color == Matizes.sky.base &&
                  (dec.border! as Border).top.width == Contornos.md,
            );

        expect(acharAnelSelecao(), isEmpty);

        await tester.tap(find.byType(ItemCard));
        expect(toques, 1);

        await tester.pumpWidget(
          _envolver(
            ItemCard(
              nome: 'Adaga Sombria',
              raridade: Raridade.raro,
              slot: 'Arma',
              bonus: '+4 ATQ',
              descricao: 'Leve e precisa.',
              icone: NomeIcone.adaga,
              selecionado: true,
              onTap: () => toques++,
            ),
          ),
        );

        final semanticaSelecionada = tester.getSemantics(find.byType(ItemCard));
        expect(
          semanticaSelecionada,
          matchesSemantics(
            label: 'Adaga Sombria, Raro, Arma, +4 ATQ, Leve e precisa.',
            isButton: true,
            hasSelectedState: true,
            isSelected: true,
            hasTapAction: true,
          ),
        );
        expect(acharAnelSelecao(), isNotEmpty);

        await tester.pumpWidget(
          _envolver(
            const ItemCard(
              nome: 'Adaga Sombria',
              raridade: Raridade.comum,
              slot: 'Arma',
              bonus: '+1 ATQ',
              descricao: 'Sem ícone nem toque.',
            ),
          ),
        );
        final semanticaEstatica = tester.getSemantics(find.byType(ItemCard));
        expect(
          semanticaEstatica,
          matchesSemantics(
            label: 'Adaga Sombria, Comum, Arma, +1 ATQ, Sem ícone nem toque.',
            isButton: false,
            hasSelectedState: false,
            hasTapAction: false,
          ),
        );

        handle.dispose();
      },
    );
  });
}
