import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/dados/save.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/partida.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/game/tracos.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/telas/combate/botoes_combate.dart';
import 'package:masmorra_viva/ui/telas/combate/faixa_equipe.dart';
import 'package:masmorra_viva/ui/telas/combate/folha_troca.dart';
import 'package:masmorra_viva/ui/telas/combate/intencao_inimigo.dart';
import 'package:masmorra_viva/ui/telas/combate/tela_combate.dart';
import 'package:material_ui/material_ui.dart';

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

  Partida criarPartidaComEquipe({
    required List<Criatura> equipe,
    required Elemento elementoMonstro,
    int semente = 42,
    TipoSala tipoSala = TipoSala.combate,
  }) {
    final rng = Rng(semente);
    final mapaBase = gerarMapa(rng);
    final salaAlvo = salasAlcancaveis(mapaBase, null).first;
    final monstroConteudo = ConteudoMonstro(
      nome: 'Golem de Teste',
      descricao: 'Guardião de teste.',
      personalidade: 'Frio',
      aparencia: inicialGelo.aparencia,
      elemento: elementoMonstro,
      fraqueza: Elemento.fogo,
      falaEntrada: 'O guardião avança devagar pela sala escura.',
      falaDerrota: 'O guardião se desfaz em pedaços.',
    );
    final mapaComMonstro = Mapa(
      salas: [
        for (final sala in mapaBase.salas)
          if (sala.andar == salaAlvo.andar && sala.coluna == salaAlvo.coluna)
            sala.copyWith(tipo: tipoSala, monstro: monstroConteudo)
          else
            sala,
      ],
    );
    return Partida(
      semente: semente,
      contadorRng: rng.avancos,
      mapa: mapaComMonstro,
      heroi: Heroi(equipe: equipe, ativa: 0, pocoes: 1),
    );
  }

  Widget criarTelaCombate(
    ProviderContainer container, {
    bool disableAnimations = true,
  }) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: criarTemaMasmorra(),
        onGenerateRoute: gerarRota,
        home: const TelaCombate(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: disableAnimations),
          child: child!,
        ),
      ),
    );
  }

  group('TelaCombate da equipe (T8.07)', () {
    testWidgets(
      'mostra selo Forte no golpe com vantagem, intenção com valor, troca pela folha muda ativa e cabe em 360x640 sem overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final equipe = [
          Criatura.inicial(inicialFogo, nivel: 3),
          Criatura.inicial(inicialGelo, nivel: 2),
          Criatura.inicial(inicialTerra, nivel: 1).copyWith(pv: 0),
        ];
        final partidaBase = criarPartidaComEquipe(
          equipe: equipe,
          elementoMonstro: Elemento.gelo,
        );

        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(42)),
            ),
            fonteConteudoProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(42)),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.read(configProvider.notifier).definirReduzirMovimento(true);
        container
            .read(partidaSalvaProvider.notifier)
            .definir(PartidaSalva(partida: partidaBase));

        final controller = container.read(partidaProvider.notifier);
        expect(controller.continuarPartidaSalva(), isTrue);
        final sala1 = salasAlcancaveis(partidaBase.mapa, null).first;
        controller.entrarSala(sala1);

        await tester.pumpWidget(criarTelaCombate(container));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(FaixaEquipe), findsOneWidget);
        expect(find.byType(IntencaoInimigo), findsOneWidget);

        // A intenção aparece com o texto e valor previstos.
        final intencao = controller.combateAtual!.intencao;
        final textoIntencao = IntencaoInimigo.textoDe(intencao);
        expect(find.text(textoIntencao), findsWidgets);
        if (intencao.tipo == TipoIntencao.ataque ||
            intencao.tipo == TipoIntencao.carregar ||
            intencao.tipo == TipoIntencao.cura) {
          expect(intencao.valorPrevisto, greaterThan(0));
          expect(textoIntencao, contains('${intencao.valorPrevisto}'));
        }

        // Golpe de fogo (Brasa) contra monstro de gelo exibe selo "Forte".
        expect(
          find.byWidgetPredicate((w) => w is Selo && w.texto == 'Forte'),
          findsWidgets,
        );
        expect(encontrarChunk('Brasa, Forte'), findsOneWidget);

        // Abre a folha de troca, valida ativa/desmaiada desabilitadas e troca para Geada.
        final botaoTrocar = encontrarChunk('Trocar');
        expect(botaoTrocar, findsOneWidget);
        await tester.ensureVisible(botaoTrocar);
        await tester.tap(botaoTrocar);
        await tester.pumpAndSettle();

        expect(find.byType(FolhaTroca), findsOneWidget);

        final opcaoAtiva = find.byWidgetPredicate(
          (w) =>
              w is Chunk &&
              (w.semantica?.startsWith('Trocar para ${inicialFogo.nome}') ??
                  false),
        );
        final opcaoDesmaiada = find.byWidgetPredicate(
          (w) =>
              w is Chunk &&
              (w.semantica?.startsWith('Trocar para ${inicialTerra.nome}') ??
                  false),
        );
        final opcaoGeada = find.byWidgetPredicate(
          (w) =>
              w is Chunk &&
              (w.semantica?.startsWith('Trocar para ${inicialGelo.nome}') ??
                  false),
        );

        expect(tester.widget<Chunk>(opcaoAtiva).habilitado, isFalse);
        expect(tester.widget<Chunk>(opcaoDesmaiada).habilitado, isFalse);
        expect(tester.widget<Chunk>(opcaoGeada).habilitado, isTrue);

        await tester.tap(opcaoGeada);
        await tester.pumpAndSettle();

        expect(find.byType(FolhaTroca), findsNothing);
        expect(controller.combateAtual!.heroi.ativa, 1);
        expect(
          controller.combateAtual!.heroi.criaturaAtiva.conteudo.nome,
          inicialGelo.nome,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'BotoesCombate mostra selo Fraco na desvantagem e desabilita golpe forte em recarga',
      (tester) async {
        final criaturaGeloNivel3 = Criatura.inicial(
          inicialGelo,
          nivel: 3,
          bonusPv: 0,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: criarTemaMasmorra(),
            home: Scaffold(
              body: BotoesCombate(
                pocoes: 1,
                feiticosRestantes: 1,
                totalFeiticos: 1,
                habilitado: true,
                reduzirMovimento: true,
                golpes: criaturaGeloNivel3.golpes,
                recargaForte: 2,
                elementoInimigo: Elemento.fogo,
                onGolpear: (_) {},
                onAtacar: () {},
                onDefender: () {},
                onUsarPocao: () {},
                onAbrirFeitico: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Gelo contra fogo é desvantagem -> selo Fraco no golpe elemental.
        expect(
          find.byWidgetPredicate((w) => w is Selo && w.texto == 'Fraco'),
          findsOneWidget,
        );
        // Golpe forte (Avalanche) em recarga fica desabilitado e mostra turnos restantes.
        expect(find.text('Recarga: 2 turnos'), findsOneWidget);
        final botaoRecarga = encontrarChunk(
          'Avalanche, em recarga por 2 turnos',
        );
        expect(botaoRecarga, findsOneWidget);
        expect(tester.widget<Chunk>(botaoRecarga).habilitado, isFalse);
      },
    );

    testWidgets(
      'BotoesCombate mostra Domar com a chance e o desabilita sem chance',
      (tester) async {
        Widget botoes(double? chance) => MaterialApp(
          theme: criarTemaMasmorra(),
          home: Scaffold(
            body: BotoesCombate(
              pocoes: 1,
              feiticosRestantes: 1,
              totalFeiticos: 1,
              habilitado: true,
              reduzirMovimento: true,
              golpes: Criatura.inicial(inicialGelo, bonusPv: 0).golpes,
              onGolpear: (_) {},
              onAtacar: () {},
              onDefender: () {},
              onUsarPocao: () {},
              onAbrirFeitico: () {},
              chanceDomar: chance,
              onDomar: () {},
            ),
          ),
        );

        await tester.pumpWidget(botoes(0.456));
        await tester.pumpAndSettle();
        expect(
          tester.widget<Chunk>(encontrarChunk('Domar 46%')).habilitado,
          isTrue,
        );

        await tester.pumpWidget(botoes(null));
        await tester.pumpAndSettle();
        expect(
          tester.widget<Chunk>(encontrarChunk('Domar')).habilitado,
          isFalse,
        );
      },
    );

    testWidgets('IntencaoInimigo formata ataque, carregar, defender e cura', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: criarTemaMasmorra(),
          home: const Scaffold(
            body: Column(
              children: [
                IntencaoInimigo(
                  intencao: Intencao(
                    tipo: TipoIntencao.ataque,
                    valorPrevisto: 7,
                  ),
                ),
                IntencaoInimigo(
                  intencao: Intencao(
                    tipo: TipoIntencao.carregar,
                    valorPrevisto: 14,
                    elemento: Elemento.fogo,
                  ),
                ),
                IntencaoInimigo(
                  intencao: Intencao(tipo: TipoIntencao.defender),
                ),
                IntencaoInimigo(
                  intencao: Intencao(tipo: TipoIntencao.cura, valorPrevisto: 6),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ataque 7'), findsWidgets);
      expect(find.text('Carregando golpe de fogo 14'), findsWidgets);
      expect(find.text('Defende'), findsWidgets);
      expect(find.text('Cura 6'), findsWidgets);
    });

    testWidgets('toque durante texto digitando completa a narração', (
      tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container
          .read(partidaProvider.notifier)
          .iniciarCombateFixo(semente: 42, andar: 1, pocoes: 1);
      final falaCompleta = container
          .read(partidaProvider.notifier)
          .combateAtual!
          .monstro
          .conteudo
          .falaEntrada;

      await tester.pumpWidget(
        criarTelaCombate(container, disableAnimations: false),
      );
      await tester.pump(Tempos.letra * 2);

      // Ainda digitando: texto completo ainda não apareceu.
      expect(find.text(falaCompleta), findsNothing);

      // Toca na narração para completar imediatamente.
      await tester.tap(find.bySemanticsLabel(falaCompleta));
      await tester.pump();

      expect(find.text(falaCompleta), findsOneWidget);
    });

    testWidgets('exibe selo Elite e selo do traço com semântica e descrição', (
      tester,
    ) async {
      final partida = criarPartidaComEquipe(
        equipe: const [criaturaInicialFogo],
        elementoMonstro: Elemento.gelo,
        tipoSala: TipoSala.elite,
      );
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
          .read(partidaSalvaProvider.notifier)
          .definir(PartidaSalva(partida: partida));
      final ctl = container.read(partidaProvider.notifier);
      expect(ctl.continuarPartidaSalva(), isTrue);
      final salaElite = salasAlcancaveis(partida.mapa, null).first;
      ctl.entrarSala(salaElite);

      final monstro = ctl.combateAtual!.monstro;
      expect(monstro.elite, isTrue);
      expect(monstro.traco, isNotNull);
      final traco = monstro.traco!;

      await tester.pumpWidget(criarTelaCombate(container));
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate((w) => w is Selo && w.texto == 'Elite'),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate((w) => w is Selo && w.texto == nomeTraco(traco)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('${nomeTraco(traco)}: ${descricaoTraco(traco)}'),
        findsOneWidget,
      );
    });
  });
}
