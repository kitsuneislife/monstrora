import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/jogo/revelacao_item.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fita.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/mapa/tela_mapa.dart';
import 'package:material_ui/material_ui.dart';

import '../../ia/fonte_falsa.dart';

(int, Sala, Sala) _encontrarCenarioBau() {
  for (var semente = 1; semente < 500; semente++) {
    final mapa = gerarMapa(Rng(semente));
    for (final s1 in salasAlcancaveis(mapa, null)) {
      for (final s2 in salasAlcancaveis(mapa, s1)) {
        if (s2.tipo == TipoSala.bau) {
          return (semente, s1, s2);
        }
      }
    }
  }
  throw StateError('Nenhuma semente gerou baú no andar 2.');
}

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
        initialRoute: Rotas.mapa,
        onGenerateRoute: gerarRota,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
      ),
    );
  }

  group('TelaBau', () {
    testWidgets(
      'sala de baú treme enquanto aguarda batizarItem, revela ItemCard e Equipar volta ao mapa com item no slot',
      (tester) async {
        final (semente, salaAndar1, salaBau) = _encontrarCenarioBau();
        final completer = Completer<NomeItem>();
        final fonteFalsa = FonteFalsa(
          aoBatizarItem: (item, tema) => completer.future,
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
        addTearDown(container.dispose);
        container.read(configProvider.notifier).definirReduzirMovimento(true);

        final controller = container.read(partidaProvider.notifier);
        controller.novaPartida(semente);
        await controller.entrarSalaComConteudo(salaAndar1);
        controller.resolverSala();
        await controller.entrarSalaComConteudo(salaBau);

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        unawaited(
          Navigator.of(tester.element(find.byType(TelaMapa)))
              .pushNamed(Rotas.bau),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Abrir baú',
          ),
          findsOneWidget,
        );

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Abrir baú',
          ),
        );
        await tester.pump();

        expect(
          find.byWidgetPredicate(
            (w) => w is TextoContornado && w.texto == 'Abrindo o baú…',
          ),
          findsOneWidget,
        );

        completer.complete(
          const NomeItem(
            nome: 'Machado de Brasas',
            descricao: 'Forjado nas fornalhas antigas.',
            icone: 'machado',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ItemCard), findsOneWidget);
        expect(find.text('Machado de Brasas'), findsOneWidget);

        await tester.tap(
          find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Equipar'),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TelaMapa), findsOneWidget);
        final partida = container.read(partidaProvider)!;
        expect(partida.salaAtual!.resolvida, isTrue);
        final equip = partida.heroi.equipamento;
        final equipado = equip.arma ?? equip.armadura ?? equip.amuleto;
        expect(equipado, isNotNull);
        expect(equipado!.nome, 'Machado de Brasas');
      },
    );

    testWidgets(
      'loot recebido via ArgumentosBau preserva bônus sorteado e Guardar volta ao mapa com item na mochila',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(9)),
            ),
            fonteConteudoProvider.overrideWithValue(FonteFalsa()),
          ],
        );
        addTearDown(container.dispose);
        container.read(configProvider.notifier).definirReduzirMovimento(true);

        final controller = container.read(partidaProvider.notifier);
        final partida = controller.novaPartida(9);
        final primeiraSala = salasAlcancaveis(partida.mapa, null).first;
        await controller.entrarSalaComConteudo(primeiraSala);

        const lootSorteado = ItemSorteado(
          slot: Slot.arma,
          raridade: Raridade.epico,
          bonus: 6,
          efeitoEspecial: EfeitoItem.queimar,
        );

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        unawaited(
          irParaBau(
            tester.element(find.byType(TelaMapa)),
            argumentos: const ArgumentosBau(
              itemSorteado: lootSorteado,
              resolverSalaAoSair: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Abrir baú',
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate((w) => w is Selo && w.texto == 'Épico'),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((w) => w is Selo && w.texto == '+6 ATQ'),
          findsOneWidget,
        );

        await tester.tap(
          find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Guardar'),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TelaMapa), findsOneWidget);
        final heroi = container.read(partidaProvider)!.heroi;
        expect(heroi.mochila, hasLength(1));
        expect(heroi.mochila.first.bonus, 6);
        expect(heroi.mochila.first.raridade, Raridade.epico);
      },
    );

    testWidgets(
      'mochila cheia ao Guardar exibe toast de descarte e fallback funciona quando fonte falha',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(3)),
            ),
            fonteConteudoProvider.overrideWithValue(
              FonteFalsa(erroItem: Exception('falha simulada')),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.read(configProvider.notifier).definirReduzirMovimento(true);

        final controller = container.read(partidaProvider.notifier);
        controller.novaPartida(3);
        for (var i = 0; i < Regras.maxMochila; i++) {
          controller.guardar(
            Item(
              id: 'antigo-$i',
              slot: Slot.arma,
              raridade: Raridade.comum,
              bonus: 1,
              nome: 'Item Antigo $i',
              descricao: 'Item guardado.',
              icone: 'adaga',
            ),
          );
        }

        await tester.pumpWidget(criarApp(container));
        await tester.pumpAndSettle();

        unawaited(
          irParaBau(
            tester.element(find.byType(TelaMapa)),
            argumentos: const ArgumentosBau(
              itemSorteado: ItemSorteado(
                slot: Slot.armadura,
                raridade: Raridade.raro,
                bonus: 4,
              ),
              resolverSalaAoSair: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Abrir baú',
          ),
        );
        await tester.pumpAndSettle();

        // Mesmo com erro na fonte remota/falsa, caiu no FonteLocal e revelou o item.
        expect(find.byType(ItemCard), findsOneWidget);

        await tester.tap(
          find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Guardar'),
        );
        await tester.pump();
        await tester.pump(Tempos.pop);

        expect(find.textContaining('Item Antigo 0'), findsWidgets);
        expect(
          container.read(partidaProvider)!.heroi.mochila,
          hasLength(Regras.maxMochila),
        );

        await tester.pump(Tempos.toastVisivel);
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'abrir item lendário passa pela revelação de Tempos.lendario antes de mostrar Equipar e Guardar',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(11)),
            ),
            fonteConteudoProvider.overrideWithValue(FonteFalsa()),
          ],
        );
        addTearDown(container.dispose);

        final controller = container.read(partidaProvider.notifier);
        controller.novaPartida(11);

        const itemLendario = Item(
          id: 'lend_bau_teste',
          slot: Slot.arma,
          raridade: Raridade.lendario,
          bonus: 9,
          efeitoEspecial: EfeitoItem.queimar,
          nome: 'Lâmina da Aurora',
          descricao: 'Brilha com o calor do primeiro sol.',
          icone: 'espada',
        );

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
        await tester.pump();

        unawaited(
          irParaBau(
            tester.element(find.byType(TelaMapa)),
            argumentos: const ArgumentosBau(
              itemPronto: itemLendario,
              resolverSalaAoSair: false,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Abrir baú',
          ),
        );
        await tester.pump();

        expect(find.byType(RevelacaoItem), findsOneWidget);
        expect(find.byType(Fita), findsOneWidget);
        expect(tester.widget<Fita>(find.byType(Fita)).texto, 'Lendário');
        expect(
          find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Equipar'),
          findsNothing,
        );
        expect(
          find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Guardar'),
          findsNothing,
        );

        await tester.pump(const Duration(milliseconds: 1400));
        expect(
          find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Equipar'),
          findsNothing,
        );

        await tester.pump(const Duration(milliseconds: 150));
        await tester.pump();

        expect(
          find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Equipar'),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Guardar'),
          findsOneWidget,
        );

        await tester.tap(
          find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Equipar'),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(TelaMapa), findsOneWidget);
        expect(
          container.read(partidaProvider)!.heroi.equipamento.arma?.nome,
          'Lâmina da Aurora',
        );
      },
    );
  });
}
