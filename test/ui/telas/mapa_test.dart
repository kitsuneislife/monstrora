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
import 'package:masmorra_viva/ui/kit/icone.dart';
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

    testWidgets(
      'nós têm 76/96 de diâmetro, ícones 34/44 e não se sobrepõem a 360 nem a 430 de largura',
      (tester) async {
        expect(NoSala.diametro, 76.0);
        expect(NoSala.diametroChefe, 96.0);
        expect(NoSala.tamanhoIcone, 34.0);
        expect(NoSala.tamanhoIconeChefe, 44.0);

        for (final largura in [360.0, 430.0]) {
          tester.view.physicalSize = Size(largura, 800);
          tester.view.devicePixelRatio = 1.0;

          final container = criarContainer(42);
          container.read(configProvider.notifier).definirReduzirMovimento(true);
          container.read(partidaProvider.notifier).novaPartida(42);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: criarTemaMasmorra(),
                initialRoute: Rotas.mapa,
                onGenerateRoute: gerarRota,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final nos = tester.widgetList<NoSala>(find.byType(NoSala)).toList();
          final rects = <Rect>[];
          for (final no in nos) {
            final finder = find.byWidget(no);
            final rect = tester.getRect(finder);
            final esperado = no.sala.tipo == TipoSala.chefe
                ? NoSala.diametroChefe
                : NoSala.diametro;
            expect(rect.width, closeTo(esperado, 0.01));
            expect(rect.height, closeTo(esperado, 0.01));

            final icone = tester.widget<Icone>(
              find.descendant(of: finder, matching: find.byType(Icone)),
            );
            expect(icone.tamanho, no.sala.tipo == TipoSala.chefe ? 44.0 : 34.0);
            rects.add(rect);
          }

          for (var i = 0; i < rects.length; i++) {
            for (var j = i + 1; j < rects.length; j++) {
              expect(
                rects[i].overlaps(rects[j]),
                isFalse,
                reason: 'Nós $i e $j se sobrepõem na largura $largura',
              );
            }
          }

          container.dispose();
        }
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets('NoSala exibe sala de elite com rótulo Elite e ícone espada', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: criarTemaMasmorra(),
          home: Scaffold(
            body: Center(
              child: NoSala(
                sala: const Sala(andar: 4, coluna: 1, tipo: TipoSala.elite),
                estado: EstadoNoSala.alcancavel,
                reduzirMovimento: true,
                onTap: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel(RegExp('Elite')), findsOneWidget);
      final icone = tester.widget<Icone>(find.byType(Icone));
      expect(icone.nome, NomeIcone.espada);
    });
  });
}
