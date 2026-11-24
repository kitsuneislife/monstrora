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
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/kit/barra_status.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fita.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/telas/combate/fita_chefe.dart';
import 'package:masmorra_viva/ui/telas/combate/folha_vitoria.dart';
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

  Future<void> avancarAteChefe(
    WidgetTester tester,
    ProviderContainer container, {
    int semente = 42,
  }) async {
    final controller = container.read(partidaProvider.notifier);
    controller.novaPartida(semente);

    while (true) {
      final atual = container.read(partidaProvider)!;
      if (atual.salaAtualAndar == Regras.andarChefe) {
        break;
      }
      final proxima = salasAlcancaveis(atual.mapa, atual.salaAtual).first;
      await controller.entrarSalaComConteudo(proxima);
      if (proxima.andar < Regras.andarChefe) {
        controller.resolverSala();
      }
    }
  }

  group('Modo Chefe (T5.08)', () {
    testWidgets(
      'passa pelas 2 trocas de fase uma vez cada, bloqueia fuga e leva a Fim na vitória',
      (tester) async {
        tester.view.physicalSize = const Size(450, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fonteFalsa = FonteFalsa(
          atraso: Duration.zero,
          aoJulgarFeitico: (_) async => const Veredito(
            interpretacao: 'Fuga pelas sombras',
            efeito: EfeitoFeitico.fugir,
            elemento: Elemento.nenhum,
            potencia: Potencia.media,
            criatividade: 2,
            narracao: 'Você tenta abrir a porta trancada.',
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
              const Meta(
                niveisMelhorias: {
                  Melhoria.coracaoDePedra: 20,
                  Melhoria.bracoForte: 10,
                  Melhoria.peleGrossa: 10,
                  Melhoria.mochilaVelha: 2,
                },
              ),
            );

        await avancarAteChefe(tester, container, semente: 42);

        final controller = container.read(partidaProvider.notifier);
        final chefeGerado = container.read(partidaProvider)!.chefe!;
        expect(controller.combateAtual!.monstro.ehChefe, isTrue);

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

        unawaited(
          Navigator.of(tester.element(find.byType(TelaMapa)))
              .pushNamed(Rotas.combate),
        );
        await tester.pumpAndSettle();

        expect(find.byType(FitaChefe), findsOneWidget);
        expect(
          find.byWidgetPredicate((w) => w is Fita && w.texto == 'Chefe'),
          findsOneWidget,
        );
        expect(find.text(chefeGerado.monstro.falaEntrada), findsOneWidget);

        final barraChefe = tester.widget<BarraStatus>(
          find.byWidgetPredicate(
            (w) => w is BarraStatus && w.rotulo == 'Vida do chefe',
          ),
        );
        expect(barraChefe.marcas, const [
          Regras.limiarFase3,
          Regras.limiarFase2,
        ]);

        // Tenta fugir com Feitiço Livre: fuga bloqueada mantém combate aberto.
        final botaoFeitico = encontrarChunk('Feitiço Livre · 1 de 1');
        await tester.ensureVisible(botaoFeitico);
        await tester.tap(botaoFeitico);
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'fugir agora');
        await tester.pump();
        await tester.ensureVisible(encontrarChunk('Lançar feitiço'));
        await tester.tap(encontrarChunk('Lançar feitiço'));
        await tester.pump();
        await tester.pump(Tempos.dadoMinimo + Tempos.toque);
        await tester.pump();

        expect(find.text(narracaoFugaBloqueada), findsOneWidget);
        await tester.ensureVisible(encontrarChunk('Continuar'));
        await tester.tap(encontrarChunk('Continuar'));
        await tester.pumpAndSettle();

        expect(find.byType(TelaCombate), findsOneWidget);
        expect(find.text(narracaoFugaBloqueada), findsOneWidget);

        // Ataca até cruzar 60% (fase 2).
        final aparicoesFase2 = <String>[];
        final aparicoesFase3 = <String>[];
        final falaFase2 = chefeGerado.falasFases[1];
        final falaFase3 = chefeGerado.falasFases[2];

        var passo = 0;
        var verificouNaoRepeticaoFase2 = false;
        var verificouNaoRepeticaoFase3 = false;

        while (controller.combateAtual != null &&
            controller.combateAtual!.resultado ==
                ResultadoCombate.emAndamento &&
            passo < 40) {
          passo++;
          await tester.ensureVisible(encontrarChunk('Investida'));
          await tester.tap(encontrarChunk('Investida'));
          await tester.pumpAndSettle();

          if (find.text(falaFase2).evaluate().isNotEmpty) {
            aparicoesFase2.add(falaFase2);
            // Turno seguinte sem mudar para fase 3 (Defender) não repete a fala.
            if (!verificouNaoRepeticaoFase2 &&
                controller.combateAtual!.resultado ==
                    ResultadoCombate.emAndamento) {
              verificouNaoRepeticaoFase2 = true;
              await tester.ensureVisible(encontrarChunk('Defender'));
              await tester.tap(encontrarChunk('Defender'));
              await tester.pumpAndSettle();
              expect(find.text(falaFase2), findsNothing);
            }
          }

          if (find.text(falaFase3).evaluate().isNotEmpty) {
            aparicoesFase3.add(falaFase3);
            if (!verificouNaoRepeticaoFase3 &&
                controller.combateAtual!.resultado ==
                    ResultadoCombate.emAndamento) {
              verificouNaoRepeticaoFase3 = true;
              await tester.ensureVisible(encontrarChunk('Defender'));
              await tester.tap(encontrarChunk('Defender'));
              await tester.pumpAndSettle();
              expect(find.text(falaFase3), findsNothing);
            }
          }
        }

        expect(aparicoesFase2, hasLength(1));
        expect(aparicoesFase3, hasLength(1));
        expect(controller.combateAtual!.monstro.fase, Regras.fase3);
        expect(controller.combateAtual!.resultado, ResultadoCombate.vitoria);

        expect(find.byType(FolhaVitoria), findsOneWidget);
        expect(find.text(chefeGerado.monstro.falaDerrota), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is Selo && w.texto == '+${Regras.ouroChefe} de ouro',
          ),
          findsOneWidget,
        );

        await tester.ensureVisible(encontrarChunk('Continuar'));
        await tester.tap(encontrarChunk('Continuar'));
        await tester.pumpAndSettle();

        expect(find.byType(TelaCombate), findsNothing);
        expect(container.read(partidaProvider)!.terminada, isTrue);
        expect(container.read(metaProvider).recorde.vitorias, 1);

        final botaoVoltar = encontrarChunk('Voltar à Taverna');
        expect(botaoVoltar, findsOneWidget);
        expect(find.text('Você venceu a Masmorra'), findsNWidgets(2));
        expect(
          ModalRoute.of(tester.element(botaoVoltar))?.settings.name,
          Rotas.fim,
        );
      },
    );
  });
}
