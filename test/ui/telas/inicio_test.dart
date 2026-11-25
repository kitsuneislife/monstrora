import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/app.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/inicio/tela_inicio.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('TelaInicio e navegação inicial', () {
    testWidgets(
      'mostra logo, botão Jogar, oculta Continuar e navega Início -> Taverna -> Início',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MediaQuery(
              data: MediaQueryData(
                size: Size(400, 800),
                disableAnimations: true,
              ),
              child: MasmorraVivaApp(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.label == 'Monstrora',
          ),
          findsOneWidget,
        );

        final botaoJogar = find.byWidgetPredicate(
          (w) => w is Chunk && w.semantica == 'Jogar',
        );
        final botaoContinuar = find.byWidgetPredicate(
          (w) => w is Chunk && w.semantica == 'Continuar',
        );
        expect(botaoJogar, findsOneWidget);
        expect(botaoContinuar, findsNothing);

        final tamanhoJogar = tester.getSize(botaoJogar);
        expect(tamanhoJogar.width, greaterThanOrEqualTo(Espaco.toqueMin));
        expect(tamanhoJogar.height, greaterThanOrEqualTo(Espaco.toqueMin));

        await tester.tap(botaoJogar);
        await tester.pumpAndSettle();

        expect(find.byType(TelaInicio), findsNothing);
        final botaoVoltar = find.byWidgetPredicate(
          (w) => w is Chunk && w.semantica == 'Voltar',
        );
        expect(botaoVoltar, findsOneWidget);

        await tester.tap(botaoVoltar);
        await tester.pumpAndSettle();

        expect(find.byType(TelaInicio), findsOneWidget);
      },
    );

    testWidgets(
      'folha de configurações atualiza os 5 toggles no configProvider',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MediaQuery(
              data: MediaQueryData(
                size: Size(400, 800),
                disableAnimations: true,
              ),
              child: MasmorraVivaApp(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(container.read(configProvider), const ConfigJogo());

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Configurações',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Configurações'), findsOneWidget);

        await tester.tap(find.text('Reduzir movimento'));
        await tester.tap(find.text('Som'));
        await tester.tap(find.text('Música'));
        await tester.tap(find.text('Vibração'));
        await tester.tap(find.text('Voz do chefe'));
        await tester.pumpAndSettle();

        expect(
          container.read(configProvider),
          const ConfigJogo(
            reduzirMovimento: true,
            som: false,
            musica: false,
            vibracao: false,
            voz: false,
          ),
        );

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Fechar configurações',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Configurações'), findsNothing);
      },
    );

    testWidgets('ProtecaoSaidaPartida pede confirmação ao tentar voltar', (
      tester,
    ) async {
      var confirmou = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: criarTemaMasmorra(),
          home: Builder(
            builder: (context) => Center(
              child: Chunk(
                matiz: Matizes.gold,
                semantica: 'Abrir',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProtecaoSaidaPartida(
                      aoConfirmarSaida: () => confirmou = true,
                      child: const Scaffold(body: Center(child: Text('Sala'))),
                    ),
                  ),
                ),
                child: TextoContornado('Abrir', contorno: Matizes.gold.edge),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(Chunk));
      await tester.pumpAndSettle();
      expect(find.text('Sala'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Sair da partida?'), findsOneWidget);

      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is Chunk && w.semantica == 'Continuar jogando',
        ),
      );
      await tester.pumpAndSettle();
      expect(confirmou, isFalse);
      expect(find.text('Sala'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate((w) => w is Chunk && w.semantica == 'Sair'),
      );
      await tester.pumpAndSettle();
      expect(confirmou, isTrue);
    });
  });
}
