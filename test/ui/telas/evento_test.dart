import 'dart:async';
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
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/telas/mapa/tela_mapa.dart';
import 'package:material_ui/material_ui.dart';

import '../../ia/fonte_falsa.dart';

const _eventoFixo = ConteudoEvento(
  titulo: 'Altar da Balança',
  texto: 'Uma balança antiga brilha no centro da câmara.',
  opcoes: [
    OpcaoEvento(
      rotulo: 'Aceitar moedas',
      resultado: 'Moedas douradas caem no seu bolso.',
      efeito: EfeitoEvento.ganhaOuro,
      intensidade: Intensidade.media,
    ),
    OpcaoEvento(
      rotulo: 'Tocar a chama',
      resultado: 'O fogo queima sua mão antes de recuar.',
      efeito: EfeitoEvento.perdeVida,
      intensidade: Intensidade.media,
    ),
    OpcaoEvento(
      rotulo: 'Seguir em silêncio',
      resultado: 'Você atravessa a sala sem mexer em nada.',
      efeito: EfeitoEvento.nada,
      intensidade: Intensidade.leve,
    ),
  ],
);

(int, Sala, Sala) _encontrarCenarioEvento() {
  for (var semente = 1; semente < 500; semente++) {
    final mapa = gerarMapa(Rng(semente));
    for (final s1 in salasAlcancaveis(mapa, null)) {
      for (final s2 in salasAlcancaveis(mapa, s1)) {
        if (s2.tipo == TipoSala.evento) {
          return (semente, s1, s2);
        }
      }
    }
  }
  throw StateError('Nenhuma semente gerou evento no andar 2.');
}

void main() {
  late String fallbackJson;

  setUpAll(() {
    fallbackJson = File('assets/fallback.json').readAsStringSync();
  });

  Future<ProviderContainer> iniciarNoEvento({
    bool reduzirMovimento = true,
  }) async {
    final (semente, salaAndar1, salaEvento) = _encontrarCenarioEvento();
    final fonteFalsa = FonteFalsa(
      aoGerarAndar: (ctx) async => Andar(
        salas: [
          for (final entrada in ctx.tiposDasSalas.entries)
            if (entrada.value == TipoSala.combate)
              ConteudoSala(indice: entrada.key, monstro: monstroFixoConteudo)
            else if (entrada.value == TipoSala.evento)
              ConteudoSala(indice: entrada.key, evento: _eventoFixo),
        ],
      ),
    );

    final container = ProviderContainer(
      overrides: [
        fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
        fonteLocalProvider.overrideWithValue(
          FonteLocal(fallbackJson, Rng(semente)),
        ),
        fonteConteudoProvider.overrideWithValue(fonteFalsa),
      ],
    );

    if (reduzirMovimento) {
      container.read(configProvider.notifier).definirReduzirMovimento(true);
    }

    final controller = container.read(partidaProvider.notifier);
    controller.novaPartida(semente);
    await controller.entrarSalaComConteudo(salaAndar1);
    controller.resolverSala();
    await controller.entrarSalaComConteudo(salaEvento);
    return container;
  }

  Widget criarNavegacao(ProviderContainer container) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: criarTemaMasmorra(),
        initialRoute: Rotas.mapa,
        onGenerateRoute: gerarRota,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
      ),
    );
  }

  group('TelaEvento', () {
    testWidgets(
      'opção 1 ganha ouro (+10 de ouro), resolve sala e volta ao mapa',
      (tester) async {
        final container = await iniciarNoEvento();
        addTearDown(container.dispose);

        await tester.pumpWidget(criarNavegacao(container));
        await tester.pumpAndSettle();

        unawaited(
          Navigator.of(tester.element(find.byType(TelaMapa)))
              .pushNamed(Rotas.evento),
        );
        await tester.pumpAndSettle();

        expect(find.text(_eventoFixo.titulo), findsOneWidget);
        expect(find.text(_eventoFixo.texto), findsOneWidget);

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Aceitar moedas',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(_eventoFixo.opcoes[0].resultado), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is Selo && w.texto == '+${Regras.ouroEventoMedia} de ouro',
          ),
          findsOneWidget,
        );
        expect(container.read(metaProvider).ouro, Regras.ouroEventoMedia);
        expect(
          container.read(partidaProvider)!.ouroGanho,
          Regras.ouroEventoMedia,
        );

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Continuar',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TelaMapa), findsOneWidget);
        expect(container.read(partidaProvider)!.salaAtual!.resolvida, isTrue);
      },
    );

    testWidgets(
      'opção 2 perde vida (−6 de vida), resolve sala e volta ao mapa',
      (tester) async {
        final container = await iniciarNoEvento();
        addTearDown(container.dispose);

        final pvAntes = container.read(partidaProvider)!.heroi.pv;

        await tester.pumpWidget(criarNavegacao(container));
        await tester.pumpAndSettle();

        unawaited(
          Navigator.of(tester.element(find.byType(TelaMapa)))
              .pushNamed(Rotas.evento),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Tocar a chama',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(_eventoFixo.opcoes[1].resultado), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is Selo && w.texto == '−${Regras.danoEventoMedia} de vida',
          ),
          findsOneWidget,
        );
        expect(
          container.read(partidaProvider)!.heroi.pv,
          pvAntes - Regras.danoEventoMedia,
        );

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Continuar',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TelaMapa), findsOneWidget);
        expect(container.read(partidaProvider)!.salaAtual!.resolvida, isTrue);
      },
    );

    testWidgets(
      'opção 3 sem efeito digita em máquina de escrever e toque pula até o fim',
      (tester) async {
        final container = await iniciarNoEvento(reduzirMovimento: false);
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: criarTemaMasmorra(),
              initialRoute: Rotas.evento,
              onGenerateRoute: gerarRota,
            ),
          ),
        );
        await tester.pump();

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Seguir em silêncio',
          ),
        );
        await tester.pump();
        await tester.pump(Tempos.letra * 4);

        final textoResultado = _eventoFixo.opcoes[2].resultado;
        expect(find.text(textoResultado), findsNothing);

        // Toca no texto parcial para pular a máquina de escrever até o fim.
        await tester.tap(find.text(textoResultado.substring(0, 4)));
        await tester.pump();

        expect(find.text(textoResultado), findsOneWidget);
        expect(
          find.byWidgetPredicate((w) => w is Selo && w.texto == 'Sem efeito'),
          findsOneWidget,
        );
      },
    );
  });
}
