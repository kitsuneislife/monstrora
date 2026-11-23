import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/telas/codex/tela_codex.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget criarApp(
    ProviderContainer container, {
    String rotaInicial = Rotas.codex,
  }) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: criarTemaMasmorra(),
        initialRoute: rotaInicial,
        onGenerateRoute: gerarRota,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
      ),
    );
  }

  group('TelaCodex', () {
    testWidgets(
      'vagas vazias mostram "?" e "Ainda não encontrado" com total de Regras.vagasCodex',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) => w is Selo && w.texto == '0/${Regras.vagasCodex}',
          ),
          findsOneWidget,
        );
        expect(find.text('?'), findsWidgets);
        expect(find.text('Ainda não encontrado'), findsWidgets);

        final grid = tester.widget<GridView>(find.byType(GridView));
        final delegate = grid.childrenDelegate as SliverChildBuilderDelegate;
        expect(delegate.childCount, Regras.vagasCodex);
      },
    );

    testWidgets(
      'tocar num cartão preenchido abre ItemCard completo com descrição e efeito',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        container
            .read(metaProvider.notifier)
            .definirMeta(
              const Meta(
                codex: [
                  EntradaCodex(
                    id: 'lend_codex_1',
                    nome: 'Presa Carmesim',
                    descricao: 'Espada antiga sedenta por batalha.',
                    efeito: EfeitoItem.rouboVida,
                    icone: 'espada',
                    dataIso: '2026-11-23T12:00:00Z',
                  ),
                ],
              ),
            );

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) => w is Selo && w.texto == '1/${Regras.vagasCodex}',
          ),
          findsOneWidget,
        );
        expect(find.text('Presa Carmesim'), findsOneWidget);

        await tester.tap(find.text('Presa Carmesim'));
        await tester.pumpAndSettle();

        expect(find.byType(ItemCard), findsOneWidget);
        expect(find.text('Espada antiga sedenta por batalha.'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is Selo && w.texto == 'Roubo de vida',
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((w) => w is Selo && w.texto == '23/11/2026'),
          findsOneWidget,
        );

        await tester.tap(
          find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Fechar'),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ItemCard), findsNothing);
      },
    );

    testWidgets('Taverna abre TelaCodex pelo botão Codex', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(criarApp(container, rotaInicial: Rotas.taverna));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Codex'),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TelaCodex), findsOneWidget);
    });
  });
}
