import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/jogo/revelacao_item.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/telas/combate/folha_vitoria.dart';
import 'package:material_ui/material_ui.dart';

import '../../ia/fonte_falsa.dart';

void main() {
  late String fallbackJson;

  setUpAll(() {
    fallbackJson = File('assets/fallback.json').readAsStringSync();
  });

  Finder encontrarChunk(String semantica) =>
      find.byWidgetPredicate((w) => w is Chunk && w.semantica == semantica);

  group('FolhaVitoria', () {
    testWidgets(
      'com loot: abrir baú revela item na folha e Equipar equipa, resolve sala e fecha folha',
      (tester) async {
        final completer = Completer<NomeItem>();
        final fonteFalsa = FonteFalsa(
          aoBatizarItem: (item, tema) => completer.future,
        );
        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(7)),
            ),
            fonteConteudoProvider.overrideWithValue(fonteFalsa),
          ],
        );
        addTearDown(container.dispose);
        container.read(configProvider.notifier).definirReduzirMovimento(true);

        final controller = container.read(partidaProvider.notifier);
        final partida = controller.novaPartida(7);
        final sala1 = salasAlcancaveis(partida.mapa, null).first;
        await controller.entrarSalaComConteudo(sala1);
        while (controller.combateAtual?.resultado ==
            ResultadoCombate.emAndamento) {
          controller.atacar();
        }

        const loot = ItemSorteado(
          slot: Slot.arma,
          raridade: Raridade.epico,
          bonus: 5,
          efeitoEspecial: EfeitoItem.queimar,
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: criarTemaMasmorra(),
              home: Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: Chunk(
                      matiz: Matizes.sky,
                      semantica: 'Abrir folha',
                      onTap: () => unawaited(
                        mostrarFolhaVitoria(
                          context,
                          falaDerrota: 'O goblin caiu.',
                          ouroGanho: 12,
                          ehChefe: false,
                          reduzirMovimento: true,
                          loot: loot,
                          onContinuar: () => Navigator.of(context).pop(),
                        ),
                      ),
                      child: const Text('Abrir'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(encontrarChunk('Abrir folha'));
        await tester.pumpAndSettle();

        expect(find.byType(FolhaVitoria), findsOneWidget);
        expect(encontrarChunk('Abrir baú'), findsOneWidget);
        expect(encontrarChunk('Continuar'), findsNothing);

        await tester.tap(encontrarChunk('Abrir baú'));
        await tester.pump();
        expect(encontrarChunk('Abrindo o baú'), findsOneWidget);

        completer.complete(
          const NomeItem(
            nome: 'Espada Solar',
            descricao: 'Brilha com fogo antigo.',
            icone: 'espada',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(RevelacaoItem), findsOneWidget);
        expect(find.byType(ItemCard), findsOneWidget);
        expect(find.text('Espada Solar'), findsOneWidget);
        expect(encontrarChunk('Equipar'), findsOneWidget);
        expect(encontrarChunk('Guardar'), findsOneWidget);

        await tester.tap(encontrarChunk('Equipar'));
        await tester.pumpAndSettle();

        expect(find.byType(FolhaVitoria), findsNothing);
        final atual = container.read(partidaProvider)!;
        expect(atual.salaAtual!.resolvida, isTrue);
        expect(atual.heroi.equipamento.arma?.nome, 'Espada Solar');
      },
    );

    testWidgets(
      'com loot e mochila cheia: Guardar exibe toast de aviso, resolve sala e fecha folha',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(5)),
            ),
            fonteConteudoProvider.overrideWithValue(FonteFalsa()),
          ],
        );
        addTearDown(container.dispose);
        container.read(configProvider.notifier).definirReduzirMovimento(true);

        final controller = container.read(partidaProvider.notifier);
        final partida = controller.novaPartida(5);
        final sala1 = salasAlcancaveis(partida.mapa, null).first;
        await controller.entrarSalaComConteudo(sala1);
        while (controller.combateAtual?.resultado ==
            ResultadoCombate.emAndamento) {
          controller.atacar();
        }
        for (var i = 0; i < Regras.maxMochila; i++) {
          controller.guardar(
            Item(
              id: 'velho-$i',
              slot: Slot.armadura,
              raridade: Raridade.comum,
              bonus: 1,
              nome: 'Cota Velha $i',
              descricao: 'Gasta.',
              icone: 'escudo',
            ),
          );
        }

        const loot = ItemSorteado(
          slot: Slot.amuleto,
          raridade: Raridade.raro,
          bonus: 4,
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: criarTemaMasmorra(),
              home: Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: Chunk(
                      matiz: Matizes.sky,
                      semantica: 'Abrir folha',
                      onTap: () => unawaited(
                        mostrarFolhaVitoria(
                          context,
                          falaDerrota: 'Derrotado.',
                          ouroGanho: 10,
                          ehChefe: false,
                          reduzirMovimento: true,
                          loot: loot,
                          onContinuar: () => Navigator.of(context).pop(),
                        ),
                      ),
                      child: const Text('Abrir'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(encontrarChunk('Abrir folha'));
        await tester.pumpAndSettle();

        await tester.tap(encontrarChunk('Abrir baú'));
        await tester.pumpAndSettle();

        await tester.tap(encontrarChunk('Guardar'));
        await tester.pump();
        await tester.pump(Tempos.pop);

        expect(find.textContaining('Cota Velha 0'), findsWidgets);
        await tester.pump(Tempos.toastVisivel);
        await tester.pumpAndSettle();

        expect(find.byType(FolhaVitoria), findsNothing);
        final atual = container.read(partidaProvider)!;
        expect(atual.salaAtual!.resolvida, isTrue);
        expect(atual.heroi.mochila, hasLength(Regras.maxMochila));
      },
    );

    testWidgets('sem loot: mostra apenas Continuar', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      var continuou = false;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: criarTemaMasmorra(),
            home: Scaffold(
              body: FolhaVitoria(
                falaDerrota: 'Vitória simples.',
                ouroGanho: 8,
                ehChefe: false,
                reduzirMovimento: true,
                onContinuar: () => continuou = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Vitória'), findsOneWidget);
      expect(encontrarChunk('Continuar'), findsOneWidget);
      expect(encontrarChunk('Abrir baú'), findsNothing);

      await tester.tap(encontrarChunk('Continuar'));
      await tester.pump();
      expect(continuou, isTrue);
    });

    testWidgets(
      'com ganhoXp de evolução exibe Subiu para o nível 4 e Evoluiu!',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: criarTemaMasmorra(),
              home: Scaffold(
                body: FolhaVitoria(
                  falaDerrota: 'Vitória evolutiva.',
                  ouroGanho: 12,
                  ehChefe: false,
                  reduzirMovimento: true,
                  ganhoXp: const GanhoXp(
                    nivelAntes: 3,
                    xpAntes: 50,
                    xpMaxAntes: 60,
                    nivelDepois: 4,
                    xpDepois: 10,
                    xpMaxDepois: 80,
                    evoluiu: true,
                  ),
                  onContinuar: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Subiu para o nível 4'), findsWidgets);
        expect(find.text('Evoluiu!'), findsWidgets);
        expect(find.text('Nível 4'), findsOneWidget);
        expect(find.text('XP 10/80'), findsOneWidget);
      },
    );

    testWidgets('com marcoColecaoOuro exibe Marco de coleção: +N de ouro', (
      tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: criarTemaMasmorra(),
            home: Scaffold(
              body: FolhaVitoria(
                falaDerrota: 'Domado com sucesso.',
                ouroGanho: 8,
                ehChefe: false,
                reduzirMovimento: true,
                marcoColecaoOuro: 50,
                onContinuar: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Marco de coleção: +50 de ouro'), findsOneWidget);
    });
  });
}
