import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/ui/jogo/hud.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('FolhaMochila e HUD', () {
    testWidgets(
      'abre pelo HUD, equipa arma da mochila e atualiza o ATQ no HUD',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final controller = container.read(partidaProvider.notifier);
        controller.novaPartida(15);
        const arma = Item(
          id: 'lamina-1',
          slot: Slot.arma,
          raridade: Raridade.raro,
          bonus: 3,
          nome: 'Lâmina da Vigília',
          descricao: 'Afiada e leve.',
          icone: 'espada',
        );
        controller.guardar(arma);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: criarTemaMasmorra(),
              home: const Scaffold(body: SafeArea(child: HudPartida())),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: child!,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) => w is Selo && w.texto == 'ATQ ${Regras.atqInicial}',
          ),
          findsOneWidget,
        );

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Abrir mochila',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mochila (1/${Regras.maxMochila})'), findsOneWidget);
        expect(find.text('Arma — vazio'), findsOneWidget);

        final cardArma = find.byWidgetPredicate(
          (w) => w is ItemCard && w.nome == 'Lâmina da Vigília',
        );
        await tester.ensureVisible(cardArma);
        await tester.pumpAndSettle();
        await tester.tap(cardArma);
        await tester.pumpAndSettle();

        final botaoEquipar = find.byWidgetPredicate(
          (w) => w is Chunk && w.semantica == 'Equipar',
        );
        await tester.ensureVisible(botaoEquipar);
        await tester.pumpAndSettle();
        await tester.tap(botaoEquipar);
        await tester.pumpAndSettle();

        expect(
          container.read(partidaProvider)!.heroi.equipamento.arma,
          equals(arma),
        );
        expect(
          container.read(partidaProvider)!.heroi.atqEfetivo,
          Regras.atqInicial + 3,
        );
        expect(find.text('Mochila (0/${Regras.maxMochila})'), findsOneWidget);
        expect(find.text('Arma — vazio'), findsNothing);

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Fechar mochila',
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) => w is Selo && w.texto == 'ATQ ${Regras.atqInicial + 3}',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
