import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/recursos.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/feitico.dart';
import 'package:masmorra_viva/game/loot.dart' as loot;
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/game/taverna.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/kit/pilula_moeda.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/telas/bau/tela_bau.dart';
import 'package:masmorra_viva/ui/telas/combate/folha_vitoria.dart';
import 'package:masmorra_viva/ui/telas/combate/resultado_feitico.dart';
import 'package:masmorra_viva/ui/telas/combate/tela_combate.dart';
import 'package:masmorra_viva/ui/telas/mapa/tela_mapa.dart';
import 'package:material_ui/material_ui.dart';

import '../../ia/fonte_falsa.dart';

void main() {
  late String fallbackJson;

  setUpAll(() {
    fallbackJson = File('assets/fallback.json').readAsStringSync();
  });

  Finder encontrarChunk(String semantica) {
    return find.byWidgetPredicate(
      (w) => w is Chunk && w.semantica == semantica,
    );
  }

  int encontrarSementeLootSincrono({
    required bool querLoot,
    Meta meta = const Meta.inicial(),
    bool usarSequenciaCompleta = false,
  }) {
    for (var semente = 1; semente < 300; semente++) {
      final rng = Rng(semente);
      final mapa = gerarMapa(rng);
      final sala1 = salasAlcancaveis(mapa, null).first;
      if (sala1.tipo != TipoSala.combate) {
        continue;
      }
      final heroi = heroiInicial(meta);
      var estado = iniciarCombate(
        heroi: heroi,
        monstro: criarMonstro(monstroFixoConteudo, sala1.andar, rng: rng),
        andar: sala1.andar,
        feiticosRestantes: feiticosPorCombate(meta),
        rng: rng,
      );
      if (usarSequenciaCompleta) {
        estado = executarDefender(estado, rng).estado;
        estado = executarUsarPocao(estado, rng).estado;
        estado = aplicarFeitico(
          estado,
          const Veredito(
            interpretacao: 'Barreira rúnica',
            efeito: EfeitoFeitico.escudo,
            elemento: Elemento.terra,
            potencia: Potencia.media,
            criatividade: 2,
            narracao: 'Runas formam um escudo protetor.',
          ),
          sala1.andar,
          rng: rng,
        ).estado;
      }
      while (estado.resultado == ResultadoCombate.emAndamento) {
        estado = atacar(estado, rng).estado;
      }
      if (estado.resultado != ResultadoCombate.vitoria) {
        continue;
      }
      final temLoot = loot.caiItem(rng);
      if (temLoot == querLoot) {
        return semente;
      }
    }
    throw StateError('Nenhuma semente encontrada para querLoot=$querLoot.');
  }

  Widget criarApp(
    ProviderContainer container, {
    String rotaInicial = Rotas.mapa,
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

  group('TelaCombate final (T5.03)', () {
    testWidgets(
      'combate completo com os 4 botões, Item cinza sem poção, bloqueio em resolvendo/julgando e vitória sem loot volta ao mapa',
      (tester) async {
        tester.view.physicalSize = const Size(450, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final semente = encontrarSementeLootSincrono(
          querLoot: false,
          meta: const Meta(niveisMelhorias: {Melhoria.mochilaVelha: 1}),
          usarSequenciaCompleta: true,
        );
        final completerFeitico = Completer<Veredito>();
        final fonteFalsa = FonteFalsa(
          aoJulgarFeitico: (_) => completerFeitico.future,
        );

        final container = ProviderContainer(
          overrides: [
            recursosProvider.overrideWithValue(
              const Recursos(feiticoLivre: true),
            ),
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(semente)),
            ),
            fonteConteudoProvider.overrideWithValue(fonteFalsa),
          ],
        );
        addTearDown(container.dispose);
        container.read(configProvider.notifier).definirReduzirMovimento(true);
        container
            .read(metaProvider.notifier)
            .definirMeta(
              const Meta(niveisMelhorias: {Melhoria.mochilaVelha: 1}),
            );

        final controller = container.read(partidaProvider.notifier);
        final partida = controller.novaPartida(semente);
        final sala1 = salasAlcancaveis(partida.mapa, null).first;
        await controller.entrarSalaComConteudo(sala1);
        final monstro = controller.combateAtual!.monstro.conteudo;

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        unawaited(
          Navigator.of(tester.element(find.byType(TelaMapa)))
              .pushNamed(Rotas.combate),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TelaCombate), findsOneWidget);
        expect(find.text('Andar 1 de ${Regras.totalAndares}'), findsOneWidget);
        expect(find.text(monstro.falaEntrada), findsOneWidget);

        // Item (1) ativo com poção; após usar, Item (0) fica desabilitado.
        final botaoItem1 = encontrarChunk('Item (1)');
        expect(tester.widget<Chunk>(botaoItem1).habilitado, isTrue);

        await tester.ensureVisible(encontrarChunk('Defender'));
        await tester.tap(encontrarChunk('Defender'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(botaoItem1);
        await tester.tap(botaoItem1);
        await tester.pumpAndSettle();

        final botaoItem0 = encontrarChunk('Item (0)');
        expect(botaoItem0, findsOneWidget);
        expect(tester.widget<Chunk>(botaoItem0).habilitado, isFalse);

        // Em resolvendo, todos os 4 botões ficam desabilitados.
        controller.definirResolvendo(true);
        await tester.pump();
        expect(
          tester.widget<Chunk>(encontrarChunk('Investida')).habilitado,
          isFalse,
        );
        expect(
          tester.widget<Chunk>(encontrarChunk('Defender')).habilitado,
          isFalse,
        );
        expect(
          tester.widget<Chunk>(encontrarChunk('Item (0)')).habilitado,
          isFalse,
        );
        expect(
          tester
              .widget<Chunk>(encontrarChunk('Feitiço Livre · 1 de 1'))
              .habilitado,
          isFalse,
        );

        controller.definirResolvendo(false);
        await tester.pump();

        // Em julgando, os botões subjacentes também ficam desabilitados.
        final botaoFeitico = encontrarChunk('Feitiço Livre · 1 de 1');
        await tester.ensureVisible(botaoFeitico);
        await tester.tap(botaoFeitico);
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'escudo arcano');
        await tester.pump();
        final botaoLancar = encontrarChunk('Lançar feitiço');
        await tester.ensureVisible(botaoLancar);
        await tester.tap(botaoLancar);
        await tester.pump();

        expect(controller.julgando, isTrue);
        expect(
          tester
              .widget<Chunk>(
                find.descendant(
                  of: find.byType(TelaCombate),
                  matching: encontrarChunk('Investida'),
                ),
              )
              .habilitado,
          isFalse,
        );
        expect(
          tester
              .widget<Chunk>(
                find.descendant(
                  of: find.byType(TelaCombate),
                  matching: encontrarChunk('Defender'),
                ),
              )
              .habilitado,
          isFalse,
        );

        completerFeitico.complete(
          const Veredito(
            interpretacao: 'Barreira rúnica',
            efeito: EfeitoFeitico.escudo,
            elemento: Elemento.terra,
            potencia: Potencia.media,
            criatividade: 2,
            narracao: 'Runas formam um escudo protetor.',
          ),
        );
        await tester.pump(Tempos.dadoMinimo + Tempos.toque);
        await tester.pump();

        expect(find.byType(ResultadoFeiticoView), findsOneWidget);
        final continuarFeitico = encontrarChunk('Continuar');
        await tester.ensureVisible(continuarFeitico);
        await tester.tap(continuarFeitico);
        await tester.pumpAndSettle();

        // Ataca até vencer o combate.
        while (controller.combateAtual != null &&
            controller.combateAtual!.resultado ==
                ResultadoCombate.emAndamento) {
          await tester.ensureVisible(encontrarChunk('Investida'));
          await tester.tap(encontrarChunk('Investida'));
          await tester.pumpAndSettle();
        }

        expect(controller.combateAtual!.resultado, ResultadoCombate.vitoria);
        expect(find.byType(FolhaVitoria), findsOneWidget);
        expect(find.text(monstro.falaDerrota), findsOneWidget);

        final ouroEsperado = Regras.ouroMonstro(1);
        expect(
          tester.widget<PilulaMoeda>(find.byType(PilulaMoeda)).valor,
          ouroEsperado,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is Selo && w.texto == '+$ouroEsperado de ouro',
          ),
          findsOneWidget,
        );

        await tester.ensureVisible(encontrarChunk('Continuar'));
        await tester.tap(encontrarChunk('Continuar'));
        await tester.pumpAndSettle();

        expect(find.byType(TelaMapa), findsOneWidget);
        expect(find.byType(TelaCombate), findsNothing);
        expect(container.read(partidaProvider)!.salaAtual!.resolvida, isTrue);
        expect(controller.combateAtual, isNull);
      },
    );

    testWidgets(
      'vitória com loot abre baú na folha, revela item e ao equipar retorna ao mapa com sala resolvida',
      (tester) async {
        tester.view.physicalSize = const Size(450, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final semente = encontrarSementeLootSincrono(querLoot: true);
        final fonteFalsa = FonteFalsa();

        final container = ProviderContainer(
          overrides: [
            recursosProvider.overrideWithValue(
              const Recursos(feiticoLivre: true),
            ),
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(semente)),
            ),
            fonteConteudoProvider.overrideWithValue(fonteFalsa),
          ],
        );
        addTearDown(container.dispose);
        container.read(configProvider.notifier).definirReduzirMovimento(true);

        final controller = container.read(partidaProvider.notifier);
        final partida = controller.novaPartida(semente);
        final sala1 = salasAlcancaveis(partida.mapa, null).first;
        await controller.entrarSalaComConteudo(sala1);

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        unawaited(
          Navigator.of(tester.element(find.byType(TelaMapa)))
              .pushNamed(Rotas.combate),
        );
        await tester.pumpAndSettle();

        while (controller.combateAtual != null &&
            controller.combateAtual!.resultado ==
                ResultadoCombate.emAndamento) {
          await tester.ensureVisible(encontrarChunk('Investida'));
          await tester.tap(encontrarChunk('Investida'));
          await tester.pumpAndSettle();
        }

        expect(find.byType(FolhaVitoria), findsOneWidget);
        final botaoBau = encontrarChunk('Abrir baú');
        expect(botaoBau, findsOneWidget);

        await tester.ensureVisible(botaoBau);
        await tester.tap(botaoBau);
        await tester.pumpAndSettle();

        expect(find.byType(TelaBau), findsNothing);
        expect(find.byType(FolhaVitoria), findsOneWidget);
        expect(find.byType(ItemCard), findsOneWidget);

        await tester.ensureVisible(encontrarChunk('Equipar'));
        await tester.tap(encontrarChunk('Equipar'));
        await tester.pumpAndSettle();

        expect(find.byType(TelaMapa), findsOneWidget);
        expect(find.byType(TelaBau), findsNothing);
        expect(find.byType(TelaCombate), findsNothing);
        expect(container.read(partidaProvider)!.salaAtual!.resolvida, isTrue);
      },
    );

    testWidgets('derrota no combate navega para a rota Fim', (tester) async {
      tester.view.physicalSize = const Size(450, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fonteFalsa = FonteFalsa();
      final container = ProviderContainer(
        overrides: [
          fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
          fonteLocalProvider.overrideWithValue(
            FonteLocal(fallbackJson, Rng(42)),
          ),
          fonteConteudoProvider.overrideWithValue(fonteFalsa),
        ],
      );
      addTearDown(container.dispose);
      container.read(configProvider.notifier).definirReduzirMovimento(true);

      final controller = container.read(partidaProvider.notifier);
      controller.iniciarCombateFixo(semente: 42, andar: 12, pocoes: 0);

      await tester.pumpWidget(criarApp(container));
      await tester.pumpAndSettle();

      unawaited(
        Navigator.of(tester.element(find.byType(TelaMapa)))
            .pushNamed(Rotas.combate),
      );
      await tester.pumpAndSettle();

      while (controller.combateAtual != null &&
          controller.combateAtual!.resultado == ResultadoCombate.emAndamento) {
        await tester.ensureVisible(encontrarChunk('Investida'));
        await tester.tap(encontrarChunk('Investida'));
        await tester.pumpAndSettle();
      }

      expect(controller.combateAtual!.resultado, ResultadoCombate.derrota);
      expect(container.read(partidaProvider)!.terminada, isTrue);
      expect(find.byType(TelaCombate), findsNothing);
      expect(find.byType(TelaMapa), findsNothing);
      expect(encontrarChunk('Voltar à Taverna'), findsOneWidget);
      final rotaAtual = ModalRoute.of(
        tester.element(encontrarChunk('Voltar à Taverna')),
      );
      expect(rotaAtual?.settings.name, Rotas.fim);
    });

    testWidgets('sem override de recursosProvider não mostra Feitiço Livre', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(450, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
          fonteLocalProvider.overrideWithValue(
            FonteLocal(fallbackJson, Rng(42)),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(configProvider.notifier).definirReduzirMovimento(true);
      container
          .read(partidaProvider.notifier)
          .iniciarCombateFixo(semente: 42, andar: 2, pocoes: 1);

      await tester.pumpWidget(criarApp(container));
      await tester.pumpAndSettle();

      unawaited(
        Navigator.of(tester.element(find.byType(TelaMapa)))
            .pushNamed(Rotas.combate),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Feitiço Livre'), findsNothing);
    });
  });
}
