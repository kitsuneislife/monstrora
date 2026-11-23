import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart' hide Raios;
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/ui/jogo/raios.dart';
import 'package:masmorra_viva/ui/jogo/revelacao_item.dart';
import 'package:masmorra_viva/ui/kit/fita.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';

Widget _envelopar(
  Widget child, {
  ProviderContainer? container,
  bool disableAnimations = false,
}) {
  final widget = Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Center(child: child),
    ),
  );
  if (container != null) {
    return UncontrolledProviderScope(container: container, child: widget);
  }
  return ProviderScope(child: widget);
}

void main() {
  group('RevelacaoItem', () {
    testWidgets('exibe o nome escrito em todas as 5 raridades', (tester) async {
      final esperados = <(Raridade, String)>[
        (Raridade.comum, 'Comum'),
        (Raridade.incomum, 'Incomum'),
        (Raridade.raro, 'Raro'),
        (Raridade.epico, 'Épico'),
        (Raridade.lendario, 'Lendário'),
      ];

      for (final (raridade, rotulo) in esperados) {
        await tester.pumpWidget(
          _envelopar(
            RevelacaoItem(
              key: ValueKey(raridade),
              raridade: raridade,
              filho: const Text('Carta de teste'),
            ),
            disableAnimations: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) => w is TextoContornado && w.texto == rotulo,
          ),
          findsOneWidget,
          reason: 'Raridade $raridade deve mostrar o rótulo "$rotulo"',
        );
      }
    });

    testWidgets(
      'lendário exibe Fita "Lendário", raios, brilhos e conclui apenas em Tempos.lendario',
      (tester) async {
        var conclusoes = 0;

        await tester.pumpWidget(
          _envelopar(
            RevelacaoItem(
              raridade: Raridade.lendario,
              aoConcluir: () => conclusoes++,
              filho: const Text('Lâmina Solar'),
            ),
          ),
        );

        expect(find.byType(Fita), findsOneWidget);
        expect(tester.widget<Fita>(find.byType(Fita)).texto, 'Lendário');
        expect(find.byType(Raios), findsOneWidget);
        expect(find.byType(BrilhosRevelacao), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 1400));
        expect(conclusoes, 0);

        await tester.pump(const Duration(milliseconds: 150));
        expect(conclusoes, 1);

        // Desmonta para encerrar controllers contínuos antes do fim do teste.
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets('Raios desenha CustomPaint dentro de RepaintBoundary', (
      tester,
    ) async {
      await tester.pumpWidget(
        _envelopar(
          Raios(cor: Raridades.epico.glow, girar: false),
          disableAnimations: true,
        ),
      );

      final raiosFinder = find.byType(Raios);
      final boundaryFinder = find.descendant(
        of: raiosFinder,
        matching: find.byType(RepaintBoundary),
      );
      expect(boundaryFinder, findsOneWidget);

      final paintFinder = find.descendant(
        of: boundaryFinder,
        matching: find.byType(CustomPaint),
      );
      expect(paintFinder, findsOneWidget);
    });

    testWidgets(
      'com MediaQuery(disableAnimations: true), raios e brilhos não giram nem animam',
      (tester) async {
        await tester.pumpWidget(
          _envelopar(
            const RevelacaoItem(
              raridade: Raridade.lendario,
              filho: Text('Relíquia'),
            ),
            disableAnimations: true,
          ),
        );

        // Se raios ou brilhos estivessem em repeat(), pumpAndSettle falharia por timeout.
        await tester.pumpAndSettle();

        final transform = tester.widget<Transform>(
          find.descendant(
            of: find.byType(Raios),
            matching: find.byType(Transform),
          ),
        );
        final anguloInicial = transform.transform.storage[0];

        await tester.pump(Tempos.brilho);
        final transformDepois = tester.widget<Transform>(
          find.descendant(
            of: find.byType(Raios),
            matching: find.byType(Transform),
          ),
        );
        expect(transformDepois.transform.storage[0], anguloInicial);
      },
    );

    testWidgets(
      'com toggle reduzirMovimento do configProvider, raios e brilhos ficam parados',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        container.read(configProvider.notifier).definirReduzirMovimento(true);

        await tester.pumpWidget(
          _envelopar(
            const RevelacaoItem(
              raridade: Raridade.lendario,
              filho: Text('Coroa Antiga'),
            ),
            container: container,
            disableAnimations: false,
          ),
        );

        await tester.pumpAndSettle();
        expect(find.byType(Raios), findsOneWidget);
        expect(find.byType(BrilhosRevelacao), findsOneWidget);
      },
    );
  });
}
