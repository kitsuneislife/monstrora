import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/ui/jogo/encaixes_monstro.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:material_ui/material_ui.dart';

Widget _envelopar(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    theme: criarTemaMasmorra(),
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(400, 800),
        disableAnimations: disableAnimations,
      ),
      child: child,
    ),
  );
}

List<String> _caminhosDasImagens(WidgetTester tester, Finder raiz) {
  final imagens = tester.widgetList<Image>(
    find.descendant(of: raiz, matching: find.byType(Image)),
  );
  return [
    for (final img in imagens)
      if (img.image is AssetImage) (img.image as AssetImage).assetName,
  ];
}

void main() {
  group('encaixesPorCorpo e Plano B', () {
    test('cobre todos os 6 CorpoMonstro com coordenadas normalizadas', () {
      expect(encaixesPorCorpo.keys, containsAll(CorpoMonstro.values));
      expect(presetsPlanoBPorCorpo.keys, containsAll(CorpoMonstro.values));

      for (final corpo in CorpoMonstro.values) {
        final encaixe = encaixesPorCorpo[corpo]!;
        final pontos = [
          encaixe.corpo,
          encaixe.olhoEsquerdo,
          encaixe.olhoDireito,
          encaixe.boca,
          encaixe.bracoEsquerdo,
          encaixe.bracoDireito,
          encaixe.pernaEsquerda,
          encaixe.pernaDireita,
          encaixe.chifreEsquerdo,
          encaixe.chifreDireito,
        ];
        for (final p in pontos) {
          expect(p.x, inInclusiveRange(0.0, 1.0));
          expect(p.y, inInclusiveRange(0.0, 1.0));
          expect(p.escala, greaterThan(0.0));
          expect(p.escala, lessThanOrEqualTo(1.0));
        }
      }
    });

    test('aplicarPlanoB preserva corpo e cor e aplica preset fixo', () {
      for (final corpo in CorpoMonstro.values) {
        final original = AparenciaMonstro(
          corpo: corpo,
          cor: CorMonstro.roxo,
          olhos: OlhosMonstro.psychoDark,
          boca: BocaMonstro.j,
          bracos: BracosMonstro.e,
          pernas: PernasMonstro.e,
          chifres: ChifresMonstro.nenhum,
        );

        final resultado = aplicarPlanoB(original);
        final preset = presetsPlanoBPorCorpo[corpo]!;

        expect(resultado.corpo, corpo);
        expect(resultado.cor, CorMonstro.roxo);
        expect(resultado.olhos, preset.olhos);
        expect(resultado.boca, preset.boca);
        expect(resultado.bracos, preset.bracos);
        expect(resultado.pernas, preset.pernas);
        expect(resultado.chifres, preset.chifres);
      }
    });
  });

  group('MonstroMontado', () {
    testWidgets(
      'renderiza todos os 6 corpos na ordem correta de camadas do Stack',
      (tester) async {
        for (final corpo in CorpoMonstro.values) {
          final aparencia = AparenciaMonstro(
            corpo: corpo,
            cor: CorMonstro.verde,
            olhos: OlhosMonstro.blue,
            boca: BocaMonstro.a,
            bracos: BracosMonstro.b,
            pernas: PernasMonstro.c,
            chifres: ChifresMonstro.hornLarge,
          );

          await tester.pumpWidget(
            _envelopar(
              Center(
                child: MonstroMontado(
                  aparencia: aparencia,
                  montagemLivreOverride: true,
                ),
              ),
            ),
          );

          final caminhos = _caminhosDasImagens(
            tester,
            find.byType(MonstroMontado),
          );
          expect(caminhos, [
            aparencia.pernas.caminho(aparencia.cor),
            aparencia.pernas.caminho(aparencia.cor),
            aparencia.bracos.caminho(aparencia.cor),
            aparencia.bracos.caminho(aparencia.cor),
            aparencia.corpo.caminho(aparencia.cor),
            aparencia.boca.caminho,
            aparencia.olhos.caminho,
            aparencia.olhos.caminho,
            aparencia.chifres.caminho(aparencia.cor),
            aparencia.chifres.caminho(aparencia.cor),
          ]);
        }
      },
    );

    testWidgets('omite chifres quando ChifresMonstro.nenhum', (tester) async {
      const aparencia = AparenciaMonstro(
        corpo: CorpoMonstro.a,
        cor: CorMonstro.azul,
        olhos: OlhosMonstro.cuteLight,
        boca: BocaMonstro.closedHappy,
        bracos: BracosMonstro.a,
        pernas: PernasMonstro.a,
        chifres: ChifresMonstro.nenhum,
      );

      await tester.pumpWidget(
        _envelopar(
          const Center(
            child: MonstroMontado(
              aparencia: aparencia,
              montagemLivreOverride: true,
            ),
          ),
        ),
      );

      final caminhos = _caminhosDasImagens(tester, find.byType(MonstroMontado));
      expect(caminhos, hasLength(8));
    });

    testWidgets('aplica Plano B quando montagemLivreOverride é false', (
      tester,
    ) async {
      const aparencia = AparenciaMonstro(
        corpo: CorpoMonstro.c,
        cor: CorMonstro.amarelo,
        olhos: OlhosMonstro.dead,
        boca: BocaMonstro.j,
        bracos: BracosMonstro.e,
        pernas: PernasMonstro.e,
        chifres: ChifresMonstro.nenhum,
      );
      final esperada = aplicarPlanoB(aparencia);

      await tester.pumpWidget(
        _envelopar(
          const Center(
            child: MonstroMontado(
              aparencia: aparencia,
              montagemLivreOverride: false,
            ),
          ),
        ),
      );

      final caminhos = _caminhosDasImagens(tester, find.byType(MonstroMontado));
      expect(caminhos, [
        esperada.pernas.caminho(esperada.cor),
        esperada.pernas.caminho(esperada.cor),
        esperada.bracos.caminho(esperada.cor),
        esperada.bracos.caminho(esperada.cor),
        esperada.corpo.caminho(esperada.cor),
        esperada.boca.caminho,
        esperada.olhos.caminho,
        esperada.olhos.caminho,
        esperada.chifres.caminho(esperada.cor),
        esperada.chifres.caminho(esperada.cor),
      ]);
    });

    testWidgets('golpe dispara flash branco e squash e limpa timers ao sair', (
      tester,
    ) async {
      final controlador = ControladorMonstro();
      addTearDown(controlador.dispose);

      const aparencia = AparenciaMonstro(
        corpo: CorpoMonstro.b,
        cor: CorMonstro.vermelho,
        olhos: OlhosMonstro.angryRed,
        boca: BocaMonstro.closedFangs,
        bracos: BracosMonstro.c,
        pernas: PernasMonstro.b,
        chifres: ChifresMonstro.hornSmall,
      );

      await tester.pumpWidget(
        _envelopar(
          Center(
            child: MonstroMontado(
              aparencia: aparencia,
              controlador: controlador,
            ),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(MonstroMontado),
          matching: find.byType(ColorFiltered),
        ),
        findsNothing,
      );

      controlador.golpe();
      await tester.pump();

      expect(controlador.contadorGolpes, 1);
      expect(
        find.descendant(
          of: find.byType(MonstroMontado),
          matching: find.byType(ColorFiltered),
        ),
        findsOneWidget,
      );

      // Avança além do flash e do squash.
      await tester.pump(Tempos.flash);
      await tester.pump(Tempos.squash);

      expect(
        find.descendant(
          of: find.byType(MonstroMontado),
          matching: find.byType(ColorFiltered),
        ),
        findsNothing,
      );

      // Desmonta para garantir cancelamento limpo de timers.
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets(
      'respeita redução de movimento desligando respiração e piscada mas mantendo flash',
      (tester) async {
        final controlador = ControladorMonstro();
        addTearDown(controlador.dispose);

        const aparencia = AparenciaMonstro(
          corpo: CorpoMonstro.e,
          cor: CorMonstro.branco,
          olhos: OlhosMonstro.human,
          boca: BocaMonstro.d,
          bracos: BracosMonstro.d,
          pernas: PernasMonstro.d,
          chifres: ChifresMonstro.antennaLarge,
        );

        await tester.pumpWidget(
          _envelopar(
            Center(
              child: MonstroMontado(
                aparencia: aparencia,
                controlador: controlador,
              ),
            ),
            disableAnimations: true,
          ),
        );

        // Mesmo avançando vários segundos, escala permanece 1.0 (sem respiração).
        await tester.pump(const Duration(seconds: 5));
        final transform = tester.widget<Transform>(
          find
              .descendant(
                of: find.byType(MonstroMontado),
                matching: find.byType(Transform),
              )
              .first,
        );
        expect(transform.transform.storage[0], 1.0);
        expect(transform.transform.storage[5], 1.0);

        // Golpe ainda ativa flash branco em modo de movimento reduzido.
        controlador.golpe();
        await tester.pump();
        expect(
          find.descendant(
            of: find.byType(MonstroMontado),
            matching: find.byType(ColorFiltered),
          ),
          findsOneWidget,
        );

        await tester.pump(Tempos.flash);
        expect(
          find.descendant(
            of: find.byType(MonstroMontado),
            matching: find.byType(ColorFiltered),
          ),
          findsNothing,
        );
      },
    );
  });

  group('VitrineMonstros', () {
    testWidgets(
      'renderiza sem overflow, sorteia aparências, dispara golpe e alterna Plano B',
      (tester) async {
        await tester.pumpWidget(_envelopar(const VitrineMonstros()));

        expect(find.text('Vitrine de monstros'), findsWidgets);
        expect(find.byType(MonstroMontado), findsOneWidget);
        expect(tester.takeException(), isNull);

        final antes = _caminhosDasImagens(tester, find.byType(MonstroMontado));

        // Sortear nova aparência via Rng.
        await tester.tap(find.text('Sortear').last);
        await tester.pump();
        final depois = _caminhosDasImagens(tester, find.byType(MonstroMontado));
        expect(depois, isNot(equals(antes)));

        // Disparar golpe.
        await tester.tap(find.text('Golpe').last);
        await tester.pump();
        expect(
          find.descendant(
            of: find.byType(MonstroMontado),
            matching: find.byType(ColorFiltered),
          ),
          findsOneWidget,
        );
        await tester.pump(Tempos.flash);
        await tester.pump(Tempos.squash);

        // Alternar para Plano B.
        await tester.tap(find.text('Usar plano B').last);
        await tester.pump();
        expect(find.text('Plano B'), findsWidgets);
        expect(tester.takeException(), isNull);

        // Desmonta com limpeza de timers.
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  });
}
