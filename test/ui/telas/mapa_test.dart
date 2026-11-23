import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/jogo/hud.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/combate/tela_combate.dart';
import 'package:masmorra_viva/ui/telas/mapa/no_sala.dart';
import 'package:masmorra_viva/ui/telas/mapa/tela_mapa.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late String fallbackJson;

  setUpAll(() {
    fallbackJson = File('assets/fallback.json').readAsStringSync();
  });

  ProviderContainer criarContainer(int semente) {
    return ProviderContainer(
      overrides: [
        fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
        fonteLocalProvider.overrideWithValue(
          FonteLocal(fallbackJson, Rng(semente)),
        ),
        fonteConteudoProvider.overrideWithValue(
          FonteLocal(fallbackJson, Rng(semente)),
        ),
      ],
    );
  }

  group('TelaMapa', () {
    testWidgets(
      'partida nova mostra Andar 1 de 8, HUD e só salas alcançáveis respondem ao toque',
      (tester) async {
        const semente = 42;
        final container = criarContainer(semente);
        addTearDown(container.dispose);

        container.read(configProvider.notifier).definirReduzirMovimento(true);
        final controller = container.read(partidaProvider.notifier);
        final partida = controller.novaPartida(semente);
        final alcancaveis = salasAlcancaveis(partida.mapa, null);
        final bloqueadaAndar2 = partida.mapa.salasDoAndar(2).first;

        await tester.pumpWidget(
          UncontrolledProviderScope(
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
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(HudPartida), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is TextoContornado && w.texto == 'Andar 1 de 8',
          ),
          findsOneWidget,
        );

        // Toca numa sala bloqueada do andar 2: não deve entrar nem sair do mapa.
        final noBloqueado = find.byWidgetPredicate(
          (w) =>
              w is NoSala &&
              w.sala.andar == bloqueadaAndar2.andar &&
              w.sala.coluna == bloqueadaAndar2.coluna,
        );
        await tester.ensureVisible(noBloqueado);
        await tester.pumpAndSettle();
        await tester.tap(noBloqueado, warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(container.read(partidaProvider)!.salaAtual, isNull);
        expect(find.byType(TelaMapa), findsOneWidget);

        // Toca numa sala alcançável do andar 1: entra na sala e navega.
        final alvo = alcancaveis.first;
        final noAlcancavel = find.byWidgetPredicate(
          (w) =>
              w is NoSala &&
              w.sala.andar == alvo.andar &&
              w.sala.coluna == alvo.coluna,
        );
        await tester.ensureVisible(noAlcancavel);
        await tester.pumpAndSettle();
        await tester.tap(noAlcancavel);
        await tester.pumpAndSettle();

        final salaAtual = container.read(partidaProvider)!.salaAtual;
        expect(salaAtual, isNotNull);
        expect(salaAtual!.andar, alvo.andar);
        expect(salaAtual.coluna, alvo.coluna);
        expect(find.byType(TelaCombate), findsOneWidget);
      },
    );

    testWidgets('NoSala expõe semântica com tipo, andar e estado', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: criarTemaMasmorra(),
            home: Scaffold(
              body: Center(
                child: NoSala(
                  sala: const Sala(
                    andar: 3,
                    coluna: 1,
                    tipo: TipoSala.fogueira,
                  ),
                  estado: EstadoNoSala.alcancavel,
                  reduzirMovimento: true,
                  onTap: () {},
                ),
              ),
            ),
          ),
        );

        final semantica = tester.getSemantics(find.byType(NoSala));
        expect(semantica.label, contains('Fogueira'));
        expect(semantica.label, contains('andar 3'));
        expect(semantica.label, contains('alcançável'));
      } finally {
        handle.dispose();
      }
    });
  });
}
