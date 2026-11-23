import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/mapa/tela_mapa.dart';
import 'package:material_ui/material_ui.dart';

import '../../ia/fonte_falsa.dart';

(int, Sala, Sala) _encontrarCenarioFogueira() {
  for (var semente = 1; semente < 500; semente++) {
    final mapa = gerarMapa(Rng(semente));
    for (final s1 in salasAlcancaveis(mapa, null)) {
      for (final s2 in salasAlcancaveis(mapa, s1)) {
        if (s2.tipo == TipoSala.fogueira) {
          return (semente, s1, s2);
        }
      }
    }
  }
  throw StateError('Nenhuma semente gerou fogueira no andar 2.');
}

void main() {
  late String fallbackJson;

  setUpAll(() {
    fallbackJson = File('assets/fallback.json').readAsStringSync();
  });

  Future<ProviderContainer> iniciarNaFogueira({
    required Intensidade intensidadeDano,
  }) async {
    final (semente, salaAndar1, salaFogueira) = _encontrarCenarioFogueira();
    final fonteFalsa = FonteFalsa();
    final container = ProviderContainer(
      overrides: [
        fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
        fonteLocalProvider.overrideWithValue(
          FonteLocal(fallbackJson, Rng(semente)),
        ),
        fonteConteudoProvider.overrideWithValue(fonteFalsa),
      ],
    );
    container.read(configProvider.notifier).definirReduzirMovimento(true);

    final controller = container.read(partidaProvider.notifier);
    controller.novaPartida(semente);
    await controller.entrarSalaComConteudo(salaAndar1);

    // Aplica dano controlado via combate para ferir o herói antes da fogueira.
    while (container.read(partidaProvider)!.heroi.pv > 18 &&
        controller.combateAtual?.resultado.name == 'emAndamento') {
      controller.defender();
      if (intensidadeDano == Intensidade.forte &&
          container.read(partidaProvider)!.heroi.pv > 12) {
        controller.atacar();
      }
    }
    if (controller.combateAtual?.resultado.name == 'emAndamento') {
      while (controller.combateAtual?.resultado.name == 'emAndamento') {
        controller.atacar();
      }
    }
    controller.resolverSala();
    await controller.entrarSalaComConteudo(salaFogueira);
    return container;
  }

  Widget criarApp(ProviderContainer container) {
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

  group('TelaFogueira', () {
    testWidgets(
      'cura 40% da vida máxima sem ultrapassar o máximo, não cura duas vezes e volta ao mapa',
      (tester) async {
        final container = await iniciarNaFogueira(
          intensidadeDano: Intensidade.forte,
        );
        addTearDown(container.dispose);

        final pvAntes = container.read(partidaProvider)!.heroi.pv;
        final pvMax = container.read(partidaProvider)!.heroi.pvMax;
        final curaEsperada = (pvMax * Regras.curaFogueiraFracao).round();
        final pvEsperado = (pvAntes + curaEsperada).clamp(0, pvMax);
        final deltaEsperado = pvEsperado - pvAntes;

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        unawaited(
          Navigator.of(tester.element(find.byType(TelaMapa)))
              .pushNamed(Rotas.fogueira),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) => w is TextoContornado && w.texto == 'Você descansa',
          ),
          findsOneWidget,
        );
        expect(container.read(partidaProvider)!.heroi.pv, pvEsperado);
        expect(
          container.read(partidaProvider)!.heroi.pv,
          lessThanOrEqualTo(pvMax),
        );

        if (deltaEsperado > 0) {
          expect(
            find.byWidgetPredicate(
              (w) => w is Selo && w.texto == '+$deltaEsperado de vida',
            ),
            findsOneWidget,
          );
        }

        // Segunda chamada a descansar na mesma sala é idempotente.
        expect(container.read(partidaProvider.notifier).descansar(), 0);
        expect(container.read(partidaProvider)!.heroi.pv, pvEsperado);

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

    testWidgets('vida quase cheia não ultrapassa o máximo', (tester) async {
      final (semente, salaAndar1, salaFogueira) = _encontrarCenarioFogueira();
      final container = ProviderContainer(
        overrides: [
          fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
          fonteLocalProvider.overrideWithValue(
            FonteLocal(fallbackJson, Rng(semente)),
          ),
          fonteConteudoProvider.overrideWithValue(FonteFalsa()),
        ],
      );
      addTearDown(container.dispose);
      container.read(configProvider.notifier).definirReduzirMovimento(true);

      final controller = container.read(partidaProvider.notifier);
      controller.novaPartida(semente);
      await controller.entrarSalaComConteudo(salaAndar1);
      while (controller.combateAtual?.resultado.name == 'emAndamento') {
        controller.atacar();
      }
      controller.resolverSala();
      await controller.entrarSalaComConteudo(salaFogueira);

      final pvAntes = container.read(partidaProvider)!.heroi.pv;
      final pvMax = container.read(partidaProvider)!.heroi.pvMax;
      expect(pvAntes, lessThanOrEqualTo(pvMax));

      await tester.pumpWidget(criarApp(container));
      await tester.pumpAndSettle();

      unawaited(
        Navigator.of(tester.element(find.byType(TelaMapa)))
            .pushNamed(Rotas.fogueira),
      );
      await tester.pumpAndSettle();

      expect(
        container.read(partidaProvider)!.heroi.pv,
        lessThanOrEqualTo(pvMax),
      );
      expect(container.read(partidaProvider)!.heroi.pv, pvMax);
    });
  });
}
