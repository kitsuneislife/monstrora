import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/ui/jogo/encaixes_monstro.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _carregarFontesReais() async {
  final fredoka = FontLoader(Fontes.display);
  for (final caminho in const [
    'assets/fonts/Fredoka-Medium.ttf',
    'assets/fonts/Fredoka-SemiBold.ttf',
    'assets/fonts/Fredoka-Bold.ttf',
  ]) {
    final bytes = File(caminho).readAsBytesSync();
    fredoka.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  }
  await fredoka.load();

  final figtree = FontLoader(Fontes.texto);
  for (final caminho in const [
    'assets/fonts/Figtree-Medium.ttf',
    'assets/fonts/Figtree-Bold.ttf',
  ]) {
    final bytes = File(caminho).readAsBytesSync();
    figtree.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  }
  await figtree.load();
}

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
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _carregarFontesReais();
  });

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

  group('Conferência visual (fallback.json)', () {
    testWidgets('renderiza os 20 monstros do fallback.json em grade 5x4', (
      tester,
    ) async {
      const tamanho = Size(1100, 980);
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mapa = jsonDecode(
        File('assets/fallback.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final monstrosRaw = mapa['monstros'] as List<dynamic>;
      expect(monstrosRaw, hasLength(20));

      final monstros = [
        for (final item in monstrosRaw)
          (
            nome: (item as Map<String, dynamic>)['nome'] as String,
            aparencia: AparenciaMonstro.fromJson(
              Map<String, dynamic>.from(item['aparencia'] as Map),
            ),
          ),
      ];

      final chaveGolden = GlobalKey();

      await tester.pumpWidget(
        MaterialApp(
          theme: criarTemaMasmorra(),
          debugShowCheckedModeBanner: false,
          home: MediaQuery(
            data: const MediaQueryData(size: tamanho, disableAnimations: true),
            child: RepaintBoundary(
              key: chaveGolden,
              child: ColoredBox(
                color: CoresJogo.noiteBase,
                child: Padding(
                  padding: const EdgeInsets.all(Espaco.s5),
                  child: Column(
                    children: [
                      TextoContornado(
                        'Vitrine de conferência — 20 monstros (fallback.json)',
                        contorno: Matizes.navy.edge,
                        tamanho: 22,
                      ),
                      const SizedBox(height: Espaco.s4),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (var linha = 0; linha < 4; linha++)
                              Expanded(
                                child: Row(
                                  children: [
                                    for (var col = 0; col < 5; col++)
                                      Expanded(
                                        child: Builder(
                                          builder: (context) {
                                            final m = monstros[linha * 5 + col];
                                            return Padding(
                                              padding: const EdgeInsets.all(
                                                Espaco.s2,
                                              ),
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  MonstroMontado(
                                                    aparencia: m.aparencia,
                                                    tamanho: 146,
                                                    montagemLivreOverride: true,
                                                    semantica: m.nome,
                                                  ),
                                                  const SizedBox(
                                                    height: Espaco.s1,
                                                  ),
                                                  Text(
                                                    m.nome,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                      fontFamily:
                                                          Fontes.display,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 13,
                                                      color: CoresJogo.branco,
                                                      decoration:
                                                          TextDecoration.none,
                                                    ),
                                                  ),
                                                  Text(
                                                    'Corpo ${m.aparencia.corpo.name.toUpperCase()} · ${m.aparencia.cor.name}',
                                                    maxLines: 1,
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                      fontFamily: Fontes.texto,
                                                      fontSize: 11,
                                                      color: Papel.paper3,
                                                      decoration:
                                                          TextDecoration.none,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final caminhosUnicos = <String>{};
      for (final m in monstros) {
        final a = m.aparencia;
        caminhosUnicos.add(a.corpo.caminho(a.cor));
        caminhosUnicos.add(a.bracos.caminho(a.cor));
        caminhosUnicos.add(a.pernas.caminho(a.cor));
        caminhosUnicos.add(a.olhos.caminho);
        caminhosUnicos.add(a.boca.caminho);
        final chifre = a.chifres.caminho(a.cor);
        if (chifre != null) {
          caminhosUnicos.add(chifre);
        }
      }

      await tester.runAsync(() async {
        final contexto = chaveGolden.currentContext!;
        for (final caminho in caminhosUnicos) {
          await precacheImage(AssetImage(caminho), contexto);
        }
      });
      await tester.pump();

      await expectLater(
        find.byKey(chaveGolden),
        matchesGoldenFile('../../docs/log/2026-11-21-vitrine-monstros.png'),
      );
    });

    testWidgets('evoluida: true desenha com tamanho 1,1x', (tester) async {
      const aparencia = AparenciaMonstro(
        corpo: CorpoMonstro.a,
        cor: CorMonstro.vermelho,
        olhos: OlhosMonstro.angryRed,
        boca: BocaMonstro.a,
        bracos: BracosMonstro.b,
        pernas: PernasMonstro.b,
        chifres: ChifresMonstro.hornLarge,
      );

      await tester.pumpWidget(
        _envelopar(
          const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MonstroMontado(
                  key: Key('normal'),
                  aparencia: aparencia,
                  tamanho: 100,
                ),
                MonstroMontado(
                  key: Key('evoluida'),
                  aparencia: aparencia,
                  tamanho: 100,
                  evoluida: true,
                ),
              ],
            ),
          ),
          disableAnimations: true,
        ),
      );
      await tester.pump();

      final tamanhoNormal = tester.getSize(find.byKey(const Key('normal')));
      final tamanhoEvoluida = tester.getSize(find.byKey(const Key('evoluida')));

      expect(tamanhoNormal.width, 100);
      expect(tamanhoNormal.height, 100);
      expect(tamanhoEvoluida.width, closeTo(110, 0.01));
      expect(tamanhoEvoluida.height, closeTo(110, 0.01));
    });
  });
}
