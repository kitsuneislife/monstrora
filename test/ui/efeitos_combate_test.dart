import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/ui/jogo/efeito_arena.dart';
import 'package:masmorra_viva/ui/jogo/efeitos_combate.dart';
import 'package:masmorra_viva/ui/jogo/moedas_voando.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/jogo/numero_dano.dart';
import 'package:masmorra_viva/ui/jogo/tremor.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/pilula_moeda.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget envolver({
    required Widget child,
    ProviderContainer? container,
    bool disableAnimations = false,
  }) {
    final app = MaterialApp(
      theme: criarTemaMasmorra(),
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(disableAnimations: disableAnimations),
        child: inner!,
      ),
      home: Scaffold(body: child),
    );
    if (container != null) {
      return UncontrolledProviderScope(container: container, child: app);
    }
    return app;
  }

  group('reduzirMovimento', () {
    testWidgets('combina MediaQuery.disableAnimations e configProvider', (
      tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      late bool valorAtual;
      await tester.pumpWidget(
        envolver(
          container: container,
          child: Consumer(
            builder: (context, ref, _) {
              valorAtual = reduzirMovimento(context, ref: ref);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(valorAtual, isFalse);

      container.read(configProvider.notifier).definirReduzirMovimento(true);
      await tester.pump();
      expect(valorAtual, isTrue);

      container.read(configProvider.notifier).definirReduzirMovimento(false);
      await tester.pump();
      expect(valorAtual, isFalse);

      await tester.pumpWidget(
        envolver(
          container: container,
          disableAnimations: true,
          child: Consumer(
            builder: (context, ref, _) {
              valorAtual = reduzirMovimento(context, ref: ref);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(valorAtual, isTrue);
    });
  });

  group('CamadaEfeitosCombate e efeitos de combate (T6.01)', () {
    testWidgets(
      'golpe normal dispara golpe no monstro, tremida de 6 px e número sobe 40 px em Tempos.numeroSobe',
      (tester) async {
        final controladorMonstro = ControladorMonstro();
        final controladorTremor = ControladorTremor();
        final controladorEfeitos = ControladorEfeitosCombate();
        addTearDown(() {
          controladorEfeitos.dispose();
          controladorTremor.dispose();
          controladorMonstro.dispose();
        });

        var golpes = 0;

        await tester.pumpWidget(
          envolver(
            child: CamadaEfeitosCombate(
              controlador: controladorEfeitos,
              controladorMonstro: controladorMonstro,
              controladorTremor: controladorTremor,
              onGolpe: () => golpes++,
              child: Tremor(
                controlador: controladorTremor,
                child: const Center(child: Text('Arena')),
              ),
            ),
          ),
        );

        final centroInicialArena = tester.getCenter(find.text('Arena'));

        controladorEfeitos.reproduzirEventos(const [
          EventoCombate.danoNoMonstro(12),
        ]);
        await tester.pump();

        expect(golpes, 1);
        expect(controladorMonstro.contadorGolpes, 1);
        expect(controladorTremor.amplitude, Tremor.amplitudeGolpe);
        expect(controladorTremor.duracao, Tempos.squash);
        expect(find.byType(NumeroDano), findsOneWidget);

        final textoDano = tester.widget<TextoContornado>(
          find.descendant(
            of: find.byType(NumeroDano),
            matching: find.byType(TextoContornado),
          ),
        );
        expect(textoDano.texto, '-12');
        expect(textoDano.tamanho, NumeroDano.tamanhoNormal);
        expect(textoDano.cor, CoresJogo.branco);
        expect(textoDano.contorno, Matizes.red.edge);

        final yInicialNumero = tester
            .getTopLeft(find.byType(TextoContornado))
            .dy;

        // No meio da tremida (120 ms / 2), a arena desloca horizontalmente até 6 px.
        await tester.pump(Tempos.squash ~/ 2);
        final centroDuranteTremor = tester.getCenter(find.text('Arena'));
        final dxTremor = (centroDuranteTremor.dx - centroInicialArena.dx).abs();
        expect(dxTremor, greaterThan(0));
        expect(dxTremor, lessThanOrEqualTo(Tremor.amplitudeGolpe));

        // Próximo do fim da subida, o número subiu quase os 40 px completos.
        await tester.pump(Tempos.numeroSobe - Tempos.squash);
        final yFinalNumero = tester.getTopLeft(find.byType(TextoContornado)).dy;
        final subida = yInicialNumero - yFinalNumero;
        expect(subida, greaterThan(30));
        expect(subida, lessThanOrEqualTo(NumeroDano.deslocamentoSubida));

        await tester.pumpAndSettle();
        expect(find.byType(NumeroDano), findsNothing);
        expect(tester.getCenter(find.text('Arena')), centroInicialArena);
      },
    );

    testWidgets(
      'crítico pareado com danoNoMonstro faz pausa, anel dourado, tremida 12 px e número ouro sem duplicar',
      (tester) async {
        final controladorMonstro = ControladorMonstro();
        final controladorTremor = ControladorTremor();
        final controladorEfeitos = ControladorEfeitosCombate();
        addTearDown(() {
          controladorEfeitos.dispose();
          controladorTremor.dispose();
          controladorMonstro.dispose();
        });

        var criticos = 0;
        var golpes = 0;

        await tester.pumpWidget(
          envolver(
            child: CamadaEfeitosCombate(
              controlador: controladorEfeitos,
              controladorMonstro: controladorMonstro,
              controladorTremor: controladorTremor,
              onGolpe: () => golpes++,
              onCritico: () => criticos++,
              child: Tremor(
                controlador: controladorTremor,
                child: const Center(child: Text('Arena')),
              ),
            ),
          ),
        );

        final centroInicialArena = tester.getCenter(find.text('Arena'));

        controladorEfeitos.reproduzirEventos(const [
          EventoCombate.critico(valor: 24),
          EventoCombate.danoNoMonstro(24),
        ]);
        await tester.pump();

        // Durante a pausa de impacto (60 ms), o anel e o número ainda não apareceram.
        expect(find.byType(AnelCritico), findsNothing);
        expect(find.byType(NumeroDano), findsNothing);
        expect(criticos, 0);

        // Após Tempos.pausaCritico, o impacto crítico dispara uma única vez.
        await tester.pump(Tempos.pausaCritico);
        expect(criticos, 1);
        expect(golpes, 0);
        expect(controladorMonstro.contadorGolpes, 1);
        expect(controladorTremor.amplitude, Tremor.amplitudeCritico);
        expect(controladorTremor.duracao, Tempos.tremidaCritico);
        expect(find.byType(AnelCritico), findsOneWidget);
        expect(find.byType(NumeroDano), findsOneWidget);

        final textoCritico = tester.widget<TextoContornado>(
          find.descendant(
            of: find.byType(NumeroDano),
            matching: find.byType(TextoContornado),
          ),
        );
        expect(textoCritico.texto, '-24');
        expect(textoCritico.tamanho, NumeroDano.tamanhoCritico);
        expect(textoCritico.cor, Matizes.gold.base);
        expect(textoCritico.contorno, Matizes.gold.edge);

        // No ponto de pico da tremida crítica (t ≈ 0.1 de 350 ms), desloca > 6 px e <= 12 px.
        await tester.pump(Tempos.tremidaCritico ~/ 10);
        final centroCritico = tester.getCenter(find.text('Arena'));
        final dxCritico = (centroCritico.dx - centroInicialArena.dx).abs();
        expect(dxCritico, greaterThan(Tremor.amplitudeGolpe));
        expect(dxCritico, lessThanOrEqualTo(Tremor.amplitudeCritico));

        await tester.pumpAndSettle();
        expect(find.byType(AnelCritico), findsNothing);
        expect(find.byType(NumeroDano), findsNothing);
      },
    );

    testWidgets(
      'dano no herói mostra borda vermelha por Tempos.danoHeroi e cura mostra número verde',
      (tester) async {
        final controladorEfeitos = ControladorEfeitosCombate();
        addTearDown(controladorEfeitos.dispose);

        var danosHeroi = 0;

        await tester.pumpWidget(
          envolver(
            child: CamadaEfeitosCombate(
              controlador: controladorEfeitos,
              onDanoHeroi: () => danosHeroi++,
              child: const Center(child: Text('Arena')),
            ),
          ),
        );

        controladorEfeitos.reproduzirEventos(const [
          EventoCombate.danoNoHeroi(7),
        ]);
        await tester.pump();

        expect(danosHeroi, 1);
        expect(find.byType(BordaDanoHeroi), findsOneWidget);

        await tester.pump(Tempos.danoHeroi);
        expect(find.byType(BordaDanoHeroi), findsNothing);

        controladorEfeitos.reproduzirEventos(const [EventoCombate.cura(10)]);
        await tester.pump();

        final textoCura = tester.widget<TextoContornado>(
          find.descendant(
            of: find.byType(NumeroDano),
            matching: find.byType(TextoContornado),
          ),
        );
        expect(textoCura.texto, '+10');
        expect(textoCura.cor, Matizes.green.base);
        expect(textoCura.contorno, Matizes.green.edge);

        await tester.pumpAndSettle();
        expect(find.byType(NumeroDano), findsNothing);
      },
    );

    testWidgets(
      'dispararOuro lança 5 moedas voando até PilulaMoeda em Tempos.ouroVoa',
      (tester) async {
        final controladorEfeitos = ControladorEfeitosCombate();
        final chaveMoeda = GlobalKey();
        addTearDown(controladorEfeitos.dispose);

        var moedasDisparadas = 0;

        await tester.pumpWidget(
          envolver(
            child: CamadaEfeitosCombate(
              controlador: controladorEfeitos,
              chaveAlvoMoeda: chaveMoeda,
              onMoeda: () => moedasDisparadas++,
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(Espaco.s4),
                  child: PilulaMoeda(valor: 50, chaveAlvo: chaveMoeda),
                ),
              ),
            ),
          ),
        );

        controladorEfeitos.dispararOuro(origem: const Offset(200, 320));
        await tester.pump();
        await tester.pump(Tempos.ouroVoa ~/ 2);

        expect(moedasDisparadas, 1);
        expect(find.byType(MoedasVoando), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(MoedasVoando),
            matching: find.byType(Icone),
          ),
          findsNWidgets(MoedasVoando.quantidadePadrao),
        );

        await tester.pumpAndSettle();
        expect(find.byType(MoedasVoando), findsNothing);
      },
    );

    testWidgets(
      'reduzirMovimento desliga tremida, anel crítico e moedas, mantendo flash, borda e número parado',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        container.read(configProvider.notifier).definirReduzirMovimento(true);

        final controladorMonstro = ControladorMonstro();
        final controladorTremor = ControladorTremor();
        final controladorEfeitos = ControladorEfeitosCombate();
        final chaveMoeda = GlobalKey();
        addTearDown(() {
          controladorEfeitos.dispose();
          controladorTremor.dispose();
          controladorMonstro.dispose();
        });

        await tester.pumpWidget(
          envolver(
            container: container,
            child: CamadaEfeitosCombate(
              controlador: controladorEfeitos,
              controladorMonstro: controladorMonstro,
              controladorTremor: controladorTremor,
              chaveAlvoMoeda: chaveMoeda,
              child: Tremor(
                controlador: controladorTremor,
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.topRight,
                      child: PilulaMoeda(valor: 20, chaveAlvo: chaveMoeda),
                    ),
                    const Center(child: Text('Arena')),
                  ],
                ),
              ),
            ),
          ),
        );

        final centroInicial = tester.getCenter(find.text('Arena'));

        // Crítico com movimento reduzido: sem pausa, sem anel, sem tremida, mas golpe e número ficam.
        controladorEfeitos.reproduzirEventos(const [
          EventoCombate.critico(valor: 30),
          EventoCombate.danoNoMonstro(30),
          EventoCombate.danoNoHeroi(5),
        ]);
        await tester.pump();

        expect(controladorMonstro.contadorGolpes, 1);
        expect(find.byType(AnelCritico), findsNothing);
        expect(find.byType(BordaDanoHeroi), findsOneWidget);
        expect(find.byType(NumeroDano), findsOneWidget);

        final yInicialNumero = tester
            .getTopLeft(
              find.descendant(
                of: find.byType(NumeroDano),
                matching: find.byType(TextoContornado),
              ),
            )
            .dy;

        // Dispara ouro: não cria moedas voadoras em reduzirMovimento.
        controladorEfeitos.dispararOuro();
        await tester.pump(Tempos.tremidaCritico ~/ 2);

        expect(find.byType(MoedasVoando), findsNothing);
        expect(tester.getCenter(find.text('Arena')), centroInicial);
        final yDuranteNumero = tester
            .getTopLeft(
              find.descendant(
                of: find.byType(NumeroDano),
                matching: find.byType(TextoContornado),
              ),
            )
            .dy;
        expect(yDuranteNumero, yInicialNumero);

        await tester.pumpAndSettle();
        expect(find.byType(NumeroDano), findsNothing);
        expect(find.byType(BordaDanoHeroi), findsNothing);
      },
    );

    testWidgets(
      'MoedasVoando isolado com reduzirMovimento não renderiza ícones e conclui',
      (tester) async {
        var concluiu = false;
        await tester.pumpWidget(
          envolver(
            disableAnimations: true,
            child: MoedasVoando(
              origem: const Offset(100, 200),
              aoConcluir: () => concluiu = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(concluiu, isTrue);
        expect(find.byType(Icone), findsNothing);
      },
    );
  });

  group('investidas e desfechos', () {
    testWidgets(
      'criatura investe, golpe elemental acerta, monstro revida e cada impacto avisa o lado',
      (tester) async {
        final monstro = ControladorMonstro();
        final criatura = ControladorMonstro();
        final efeitos = ControladorEfeitosCombate();
        addTearDown(() {
          efeitos.dispose();
          monstro.dispose();
          criatura.dispose();
        });
        final impactos = <LadoArena>[];

        await tester.pumpWidget(
          envolver(
            child: CamadaEfeitosCombate(
              controlador: efeitos,
              controladorMonstro: monstro,
              controladorCriatura: criatura,
              investidas: true,
              intervaloPassos: Tempos.intervaloTurno,
              onImpacto: impactos.add,
              child: const SizedBox.expand(),
            ),
          ),
        );

        efeitos.reproduzirEventos(
          const [
            EventoCombate.danoNoMonstro(9),
            EventoCombate.danoNoHeroi(4, doMonstro: true),
          ],
          elementoHeroi: Elemento.fogo,
          investidaHeroi: true,
        );
        await tester.pump();

        // The creature lunges first; nothing lands until the lunge peaks.
        expect(criatura.ultimaReacao, ReacaoMonstro.investida);
        expect(find.byType(NumeroDano), findsNothing);
        expect(impactos, isEmpty);

        await tester.pump(Tempos.impactoInvestida);
        expect(impactos, [LadoArena.monstro]);
        expect(monstro.contadorGolpes, 1);
        final burst = tester.widget<EfeitoArena>(find.byType(EfeitoArena));
        expect(burst.tipo, TipoEfeitoArena.fogo);

        await tester.pump(Tempos.intervaloTurno);
        expect(monstro.ultimaReacao, ReacaoMonstro.investida);

        await tester.pump(Tempos.impactoInvestida);
        expect(impactos, [LadoArena.monstro, LadoArena.criatura]);
        expect(criatura.ultimaReacao, ReacaoMonstro.golpe);
        expect(
          find.descendant(
            of: find.byType(NumeroDano),
            matching: find.byWidgetPredicate(
              (w) => w is TextoContornado && w.texto == '-4',
            ),
          ),
          findsOneWidget,
        );

        await tester.pumpAndSettle();
        expect(find.byType(EfeitoArena), findsNothing);
      },
    );

    testWidgets('derrota do monstro toca a saída e avisa o desfecho depois', (
      tester,
    ) async {
      final monstro = ControladorMonstro();
      final efeitos = ControladorEfeitosCombate();
      addTearDown(() {
        efeitos.dispose();
        monstro.dispose();
      });
      var desfechos = 0;

      await tester.pumpWidget(
        envolver(
          child: CamadaEfeitosCombate(
            controlador: efeitos,
            controladorMonstro: monstro,
            onDesfecho: () => desfechos++,
            child: const SizedBox.expand(),
          ),
        ),
      );

      efeitos.reproduzirEventos(const [EventoCombate.morteMonstro()]);
      await tester.pump();
      expect(monstro.ultimaReacao, ReacaoMonstro.derrota);
      expect(desfechos, 0);

      await tester.pump(Tempos.desfecho);
      expect(desfechos, 1);
      await tester.pumpAndSettle();
    });

    testWidgets('com movimento reduzido não há investida nem explosão', (
      tester,
    ) async {
      final monstro = ControladorMonstro();
      final criatura = ControladorMonstro();
      final efeitos = ControladorEfeitosCombate();
      addTearDown(() {
        efeitos.dispose();
        monstro.dispose();
        criatura.dispose();
      });
      var desfechos = 0;

      await tester.pumpWidget(
        envolver(
          disableAnimations: true,
          child: CamadaEfeitosCombate(
            controlador: efeitos,
            controladorMonstro: monstro,
            controladorCriatura: criatura,
            investidas: true,
            onDesfecho: () => desfechos++,
            child: const SizedBox.expand(),
          ),
        ),
      );

      efeitos.reproduzirEventos(const [
        EventoCombate.danoNoMonstro(9),
        EventoCombate.morteMonstro(),
      ], investidaHeroi: true);
      await tester.pump();

      expect(criatura.ultimaReacao, isNot(ReacaoMonstro.investida));
      expect(find.byType(EfeitoArena), findsNothing);
      expect(desfechos, 1);
      await tester.pumpAndSettle();
    });
  });
}
