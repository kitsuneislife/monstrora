import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/telas/codex/tela_codex.dart';
import 'package:masmorra_viva/ui/telas/inicio/tela_escolha_inicial.dart';
import 'package:masmorra_viva/ui/telas/mapa/tela_mapa.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late String fallbackJson;

  setUpAll(() {
    fallbackJson = File('assets/fallback.json').readAsStringSync();
  });

  Widget criarApp(ProviderContainer container) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: criarTemaMasmorra(),
        initialRoute: Rotas.taverna,
        onGenerateRoute: gerarRota,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
      ),
    );
  }

  group('TelaTaverna', () {
    testWidgets(
      'comprar melhoria desconta ouro e sobe nível; sem ouro botão fica desabilitado com Faltam N de ouro',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        container.read(metaProvider.notifier).definirMeta(const Meta(ouro: 25));

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        expect(find.text('Coração de Pedra'), findsOneWidget);
        expect(find.text('Faltam 5 de ouro'), findsWidgets);

        final botaoBracoForte = find.byWidgetPredicate(
          (w) =>
              w is Chunk &&
              w.semantica == 'Comprar Braço Forte, faltam 5 de ouro',
        );
        expect(tester.widget<Chunk>(botaoBracoForte).habilitado, isFalse);

        final botaoCoracao = find.byWidgetPredicate(
          (w) =>
              w is Chunk &&
              w.semantica == 'Comprar Coração de Pedra por 20 de ouro',
        );
        expect(tester.widget<Chunk>(botaoCoracao).habilitado, isTrue);

        await tester.tap(botaoCoracao);
        await tester.pumpAndSettle();

        final metaAtualizada = container.read(metaProvider);
        expect(metaAtualizada.ouro, 5);
        expect(metaAtualizada.nivelDe(Melhoria.coracaoDePedra), 1);

        expect(find.text('Faltam 35 de ouro'), findsWidgets);
        final botaoCoracaoSemOuro = find.byWidgetPredicate(
          (w) =>
              w is Chunk &&
              w.semantica == 'Comprar Coração de Pedra, faltam 35 de ouro',
        );
        expect(tester.widget<Chunk>(botaoCoracaoSemOuro).habilitado, isFalse);
      },
    );

    testWidgets(
      'melhoria no nível máximo exibe Tem e Bestiário abre TelaCodex',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        container
            .read(metaProvider.notifier)
            .definirMeta(
              const Meta(ouro: 10, niveisMelhorias: {Melhoria.mochilaVelha: 1}),
            );

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate((w) => w is Selo && w.texto == 'Tem'),
          findsOneWidget,
        );

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Bestiário',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TelaCodex), findsOneWidget);
      },
    );

    testWidgets(
      'Descer à masmorra inicia partida com bônus comprados e abre TelaMapa',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(7)),
            ),
            fonteConteudoProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(7)),
            ),
          ],
        );
        addTearDown(container.dispose);

        container.read(configProvider.notifier).definirReduzirMovimento(true);
        container
            .read(metaProvider.notifier)
            .definirMeta(
              const Meta(
                niveisMelhorias: {
                  Melhoria.coracaoDePedra: 2,
                  Melhoria.bracoForte: 1,
                },
              ),
            );

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Descer à masmorra',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TelaEscolhaInicial), findsOneWidget);

        await tester.tap(
          find.byWidgetPredicate(
            (w) =>
                w is Chunk && w.semantica == 'Escolher Brasinha, elemento Fogo',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TelaMapa), findsOneWidget);
        final partida = container.read(partidaProvider)!;
        expect(
          partida.heroi.pvMax,
          Regras.pvInicial + 2 * Regras.bonusPvCoracaoDePedra,
        );
        expect(
          partida.heroi.atqEfetivo,
          Regras.atqInicial + Regras.bonusAtqBracoForte,
        );
      },
    );

    testWidgets('exibe toast Seu ouro ficou com você após primeira derrota', (
      tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container
          .read(metaProvider.notifier)
          .definirMeta(
            const Meta(
              ouro: 18,
              recorde: RecordeMeta(
                maiorAndar: 3,
                partidasJogadas: 1,
                vitorias: 0,
              ),
            ),
          );

      await tester.pumpWidget(criarApp(container));
      await tester.pump();
      await tester.pump(Tempos.pop);

      expect(find.text('Seu ouro ficou com você'), findsWidgets);

      // Aguarda o tempo do toast encerrar para não deixar timer pendente.
      await tester.pump(Tempos.toastVisivel);
      await tester.pumpAndSettle();
    });

    testWidgets('sem override de recursosProvider não mostra Segunda Faísca', (
      tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(criarApp(container));
      await tester.pumpAndSettle();

      expect(find.text('Segunda Faísca'), findsNothing);
      expect(find.text('Coração de Pedra'), findsOneWidget);
    });
  });
}
