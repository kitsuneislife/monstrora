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
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/resumo.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/jogo/estrelas.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fita.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/fim/tela_fim.dart';
import 'package:masmorra_viva/ui/telas/taverna/tela_taverna.dart';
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

  Widget criarApp(ProviderContainer container) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: criarTemaMasmorra(),
        initialRoute: Rotas.fim,
        onGenerateRoute: gerarRota,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
      ),
    );
  }

  group('TelaFim e recorde (T5.09)', () {
    testWidgets(
      'morrer no andar 3 mostra "Você caiu no andar 3", resumo, fita Novo recorde e grava recorde na meta',
      (tester) async {
        tester.view.physicalSize = const Size(450, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final container = ProviderContainer();
        addTearDown(container.dispose);
        container.read(configProvider.notifier).definirReduzirMovimento(true);

        final controller = container.read(partidaProvider.notifier);
        controller.iniciarCombateFixo(semente: 42, andar: 3, pocoes: 0);

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) => w is TextoContornado && w.texto == 'Você caiu no andar 3',
          ),
          findsOneWidget,
        );
        expect(find.text('3 de 8'), findsOneWidget);
        expect(find.text('Andar 3'), findsOneWidget);
        expect(
          find.byWidgetPredicate((w) => w is Fita && w.texto == 'Novo recorde'),
          findsOneWidget,
        );

        final meta = container.read(metaProvider);
        expect(meta.recorde.maiorAndar, 3);
        expect(meta.recorde.partidasJogadas, 1);
        expect(meta.recorde.vitorias, 0);
        expect(container.read(partidaProvider)!.terminada, isTrue);
      },
    );

    testWidgets(
      'exibe vitória dourada, melhor feitiço lançado com empate pelo mais recente e volta à Taverna',
      (tester) async {
        tester.view.physicalSize = const Size(450, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fonteFalsa = FonteFalsa(
          atraso: Duration.zero,
          aoJulgarFeitico: (_) async => const Veredito(
            interpretacao: 'Escudo criativo',
            efeito: EfeitoFeitico.escudo,
            elemento: Elemento.terra,
            potencia: Potencia.media,
            criatividade: 4,
            narracao: 'Um escudo aparece.',
          ),
        );

        final container = ProviderContainer(
          overrides: [
            recursosProvider.overrideWithValue(
              const Recursos(feiticoLivre: true),
            ),
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(42)),
            ),
            fonteConteudoProvider.overrideWithValue(fonteFalsa),
          ],
        );
        addTearDown(container.dispose);

        container.read(configProvider.notifier).definirReduzirMovimento(true);
        container
            .read(metaProvider.notifier)
            .definirMeta(
              const Meta(niveisMelhorias: {Melhoria.segundaFaisca: 1}),
            );

        final controller = container.read(partidaProvider.notifier);
        final partida = controller.novaPartida(42);
        final sala1 = salasAlcancaveis(partida.mapa, null).first;
        controller.entrarSala(sala1);

        unawaited(controller.lancarFeitico('Primeiro feitiço'));
        await tester.pump(Tempos.dadoMinimo);
        unawaited(controller.lancarFeitico('Chuva de abacaxis'));
        await tester.pump(Tempos.dadoMinimo);

        controller.terminar(vitoria: true);

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) => w is TextoContornado && w.texto == 'Você venceu a Masmorra',
          ),
          findsOneWidget,
        );
        expect(find.text('1 de 8'), findsOneWidget);
        expect(find.text('16'), findsOneWidget);
        expect(find.text('Chuva de abacaxis'), findsOneWidget);
        expect(
          find.byWidgetPredicate((w) => w is Estrelas && w.criatividade == 4),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((w) => w is Fita && w.texto == 'Novo recorde'),
          findsOneWidget,
        );
        expect(
          container.read(metaProvider).recorde.melhorFeiticoNome,
          'Chuva de abacaxis',
        );
        expect(container.read(metaProvider).recorde.melhorFeiticoEstrelas, 4);

        await tester.ensureVisible(encontrarChunk('Voltar à Taverna'));
        await tester.tap(encontrarChunk('Voltar à Taverna'));
        await tester.pumpAndSettle();

        expect(find.byType(TelaTaverna), findsOneWidget);
        expect(find.byType(TelaFim), findsNothing);
      },
    );

    testWidgets('resumoOverride preserva campos explícitos sem mutar meta', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(450, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          recursosProvider.overrideWithValue(
            const Recursos(feiticoLivre: true),
          ),
        ],
      );
      addTearDown(container.dispose);

      const resumo = ResumoFim(
        vitoria: true,
        andarAlcancado: 8,
        monstrosDerrotados: 6,
        ouroGanho: 42,
        melhorFeitico: FeiticoRegistrado(
          texto: 'Tempestade de queijo',
          criatividade: 5,
        ),
        novoRecorde: true,
        novoRecordeAndar: true,
        novoRecordeFeitico: true,
        maiorAndarRecorde: 8,
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: criarTemaMasmorra(),
            home: const MediaQuery(
              data: MediaQueryData(
                size: Size(450, 900),
                disableAnimations: true,
              ),
              child: TelaFim(resumoOverride: resumo),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('8 de 8'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);
      expect(find.text('42'), findsOneWidget);
      expect(find.text('Tempestade de queijo'), findsOneWidget);
      expect(container.read(metaProvider).recorde.partidasJogadas, 0);
    });

    testWidgets(
      'não mostra fita Novo recorde quando não supera recorde anterior',
      (tester) async {
        tester.view.physicalSize = const Size(450, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final container = ProviderContainer();
        addTearDown(container.dispose);
        container.read(configProvider.notifier).definirReduzirMovimento(true);
        container
            .read(metaProvider.notifier)
            .definirMeta(
              const Meta(
                recorde: RecordeMeta(
                  maiorAndar: 6,
                  partidasJogadas: 1,
                  melhorFeiticoNome: 'Antigo',
                  melhorFeiticoEstrelas: 5,
                ),
              ),
            );

        final controller = container.read(partidaProvider.notifier);
        controller.iniciarCombateFixo(semente: 42, andar: 3, pocoes: 0);

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        expect(find.byType(TelaFim), findsOneWidget);
        expect(
          find.byWidgetPredicate((w) => w is Fita && w.texto == 'Novo recorde'),
          findsNothing,
        );
        expect(find.text('Andar 6'), findsOneWidget);
        expect(container.read(metaProvider).recorde.partidasJogadas, 2);
        expect(container.read(metaProvider).recorde.maiorAndar, 6);
      },
    );
  });
}
