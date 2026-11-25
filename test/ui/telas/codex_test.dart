import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/selo_elemento.dart';
import 'package:masmorra_viva/ui/telas/codex/tela_codex.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late String fallbackJson;

  setUpAll(() {
    fallbackJson = File('assets/fallback.json').readAsStringSync();
  });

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

  ProviderContainer criarContainer() {
    return ProviderContainer(
      overrides: [
        fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
        fonteLocalProvider.overrideWithValue(FonteLocal(fallbackJson, Rng(1))),
      ],
    );
  }

  group('TelaCodex', () {
    testWidgets(
      'aba Criaturas mostra contador, próximo marco e as 3 aparências de célula',
      (tester) async {
        final container = criarContainer();
        addTearDown(container.dispose);

        container
            .read(metaProvider.notifier)
            .definirMeta(
              Meta(
                especiesVistas: {inicialFogo.nome, inicialGelo.nome},
                especiesDomadas: {inicialFogo.nome},
              ),
            );

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        expect(find.text('Domadas 1 de 23'), findsOneWidget);
        expect(
          find.text('Próximo marco: 3 domadas, +25 de ouro'),
          findsOneWidget,
        );

        // Domada: nome, SeloElemento e "Domado"
        expect(find.text(inicialFogo.nome), findsOneWidget);
        expect(find.text('Domado'), findsOneWidget);
        expect(find.byType(SeloElemento), findsOneWidget);

        // Vista: nome e "Visto"
        expect(find.text(inicialGelo.nome), findsOneWidget);
        expect(find.text('Visto'), findsOneWidget);

        // Não vista: "???"
        expect(find.text('???'), findsWidgets);

        // Toque em não vista abre folha com "Ainda não encontrado"
        await tester.tap(find.text('???').first);
        await tester.pumpAndSettle();
        expect(find.text('Ainda não encontrado'), findsOneWidget);
        await tester.tap(
          find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Fechar'),
        );
        await tester.pumpAndSettle();

        // Toque em domada abre folha com descrição e personalidade
        await tester.tap(find.text(inicialFogo.nome));
        await tester.pumpAndSettle();
        expect(find.text(inicialFogo.descricao), findsOneWidget);
        expect(
          find.text('Personalidade: ${inicialFogo.personalidade}'),
          findsOneWidget,
        );
      },
    );

    testWidgets('troca para aba Itens mostra vagas vazias e detalhes de item', (
      tester,
    ) async {
      final container = criarContainer();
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

      await tester.tap(
        find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Itens'),
      );
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (w) => w is Selo && w.texto == '1/${Regras.vagasCodex}',
        ),
        findsOneWidget,
      );
      expect(find.text('Presa Carmesim'), findsOneWidget);
      expect(find.text('?'), findsWidgets);
      expect(find.text('Ainda não encontrado'), findsWidgets);

      final grid = tester.widget<GridView>(find.byType(GridView));
      final delegate = grid.childrenDelegate as SliverChildBuilderDelegate;
      expect(delegate.childCount, Regras.vagasCodex);

      await tester.tap(find.text('Presa Carmesim'));
      await tester.pumpAndSettle();

      expect(find.byType(ItemCard), findsOneWidget);
      expect(find.text('Espada antiga sedenta por batalha.'), findsOneWidget);

      await tester.tap(
        find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Fechar'),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ItemCard), findsNothing);

      // Volta para aba Criaturas
      await tester.tap(
        find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Criaturas'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Domadas 0 de 23'), findsOneWidget);
    });

    testWidgets('Taverna abre o Bestiário pela aba', (tester) async {
      final container = criarContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(criarApp(container, rotaInicial: Rotas.taverna));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Bestiário',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TelaCodex), findsOneWidget);
    });
  });
}
