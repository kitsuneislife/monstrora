import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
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

  group('Aba Descer da Taverna (T8.06)', () {
    testWidgets('cabe em 360x640, troca pela ficha e Descer inicia com gelo', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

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

      await tester.pumpWidget(criarApp(container));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(MonstroMontado), findsWidgets);
      expect(find.text(inicialFogo.nome), findsWidgets);

      final fichaGelo = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.label == 'Escolher ${inicialGelo.nome}, elemento Gelo',
      );
      expect(fichaGelo, findsOneWidget);
      await tester.tap(fichaGelo);
      await tester.pumpAndSettle();
      expect(find.text(inicialGelo.nome), findsWidgets);

      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is Chunk && w.semantica == 'Descer com ${inicialGelo.nome}',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TelaMapa), findsOneWidget);
      final partida = container.read(partidaProvider)!;
      expect(partida.heroi.criaturaAtiva.elemento, Elemento.gelo);
      expect(partida.heroi.criaturaAtiva.conteudo.nome, inicialGelo.nome);
    });
  });
}
