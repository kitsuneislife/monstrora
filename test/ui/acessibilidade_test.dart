import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/recursos.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart' hide Raios;
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/resumo.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/jogo/dado_d20.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/jogo/raios.dart';
import 'package:masmorra_viva/ui/jogo/tremor.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/combate/botoes_combate.dart';
import 'package:masmorra_viva/ui/telas/combate/tela_combate.dart';
import 'package:masmorra_viva/ui/telas/fim/tela_fim.dart';
import 'package:masmorra_viva/ui/telas/mapa/no_sala.dart';
import 'package:masmorra_viva/ui/telas/taverna/tela_taverna.dart';
import 'package:material_ui/material_ui.dart';

void _configurarTelaCompacta(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _enveloparTela({
  required Widget child,
  ProviderContainer? container,
  double escalaTexto = 1.0,
  bool disableAnimations = false,
}) {
  final app = MaterialApp(
    theme: criarTemaMasmorra(),
    onGenerateRoute: gerarRota,
    home: child,
    builder: (context, conteudo) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(escalaTexto),
        disableAnimations: disableAnimations,
      ),
      child: conteudo!,
    ),
  );
  if (container != null) {
    return UncontrolledProviderScope(container: container, child: app);
  }
  return ProviderScope(child: app);
}

Widget _enveloparComponente({
  required Widget child,
  ProviderContainer? container,
  bool disableAnimations = false,
}) {
  final base = Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Center(child: child),
    ),
  );
  if (container != null) {
    return UncontrolledProviderScope(container: container, child: base);
  }
  return ProviderScope(child: base);
}

void _verificarAlvosMinimosChunk(WidgetTester tester) {
  final chunks = find.byType(Chunk);
  expect(chunks, findsWidgets);
  for (final element in chunks.evaluate()) {
    final widget = element.widget as Chunk;
    if (widget.onTap == null) {
      continue;
    }
    final tamanho = tester.getSize(find.byWidget(widget));
    expect(
      tamanho.height,
      greaterThanOrEqualTo(Espaco.toqueMin),
      reason: 'Botão "${widget.semantica}" ficou com altura ${tamanho.height}',
    );
    expect(
      tamanho.width,
      greaterThanOrEqualTo(Espaco.toqueMin),
      reason: 'Botão "${widget.semantica}" ficou com largura ${tamanho.width}',
    );
  }
}

Future<void> _avancarAteChefe(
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

void main() {
  late String fallbackJson;

  setUpAll(() {
    fallbackJson = File('assets/fallback.json').readAsStringSync();
  });

  group('TextScaler 1,3× em tela compacta (360×780) e alvos ≥ 48 dp', () {
    testWidgets('TelaCombate (chefe) sem overflow e com botões ≥ 48 dp', (
      tester,
    ) async {
      _configurarTelaCompacta(tester);
      final errosFlutter = <FlutterErrorDetails>[];
      final anterior = FlutterError.onError;
      FlutterError.onError = errosFlutter.add;
      try {
        final fonteLocal = FonteLocal(fallbackJson, Rng(42));
        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(fonteLocal),
            fonteConteudoProvider.overrideWithValue(fonteLocal),
          ],
        );
        addTearDown(container.dispose);

        container.read(configProvider.notifier).definirReduzirMovimento(true);
        await _avancarAteChefe(container, semente: 42);
        expect(
          container
              .read(partidaProvider.notifier)
              .combateAtual!
              .monstro
              .ehChefe,
          isTrue,
        );

        await tester.pumpWidget(
          _enveloparTela(
            child: const TelaCombate(),
            container: container,
            escalaTexto: 1.3,
          ),
        );
        await tester.pumpAndSettle();
      } finally {
        FlutterError.onError = anterior;
      }

      expect(errosFlutter, isEmpty);
      expect(tester.takeException(), isNull);
      _verificarAlvosMinimosChunk(tester);
    });

    testWidgets(
      'TelaTaverna com melhorias variadas sem overflow e com botões ≥ 48 dp',
      (tester) async {
        _configurarTelaCompacta(tester);
        final errosFlutter = <FlutterErrorDetails>[];
        final anterior = FlutterError.onError;
        FlutterError.onError = errosFlutter.add;
        try {
          final container = ProviderContainer();
          addTearDown(container.dispose);
          container
              .read(metaProvider.notifier)
              .definirMeta(
                const Meta(
                  ouro: 45,
                  niveisMelhorias: {
                    Melhoria.coracaoDePedra: 2,
                    Melhoria.mochilaVelha: 1,
                  },
                ),
              );

          await tester.pumpWidget(
            _enveloparTela(
              child: const TelaTaverna(abaInicial: AbaTaverna.melhorias),
              container: container,
              escalaTexto: 1.3,
            ),
          );
          await tester.pumpAndSettle();
        } finally {
          FlutterError.onError = anterior;
        }

        expect(errosFlutter, isEmpty);
        expect(tester.takeException(), isNull);
        _verificarAlvosMinimosChunk(tester);
      },
    );

    testWidgets(
      'TelaFim (vitória, novo recorde e melhor feitiço) sem overflow e botão ≥ 48 dp',
      (tester) async {
        _configurarTelaCompacta(tester);
        final errosFlutter = <FlutterErrorDetails>[];
        final anterior = FlutterError.onError;
        FlutterError.onError = errosFlutter.add;
        try {
          final container = ProviderContainer();
          addTearDown(container.dispose);
          container.read(configProvider.notifier).definirReduzirMovimento(true);

          const resumo = ResumoFim(
            vitoria: true,
            andarAlcancado: 8,
            monstrosDerrotados: 11,
            ouroGanho: 340,
            novoRecorde: true,
            novoRecordeAndar: true,
            novoRecordeFeitico: true,
            maiorAndarRecorde: 8,
            melhorFeitico: FeiticoRegistrado(
              texto:
                  'Chuva de queijos derretidos flamejantes com orégano arcano',
              criatividade: 5,
            ),
          );

          await tester.pumpWidget(
            _enveloparTela(
              child: const TelaFim(resumoOverride: resumo),
              container: container,
              escalaTexto: 1.3,
            ),
          );
          await tester.pumpAndSettle();
        } finally {
          FlutterError.onError = anterior;
        }

        expect(errosFlutter, isEmpty);
        expect(tester.takeException(), isNull);
        _verificarAlvosMinimosChunk(tester);
      },
    );
  });

  group('Semantics em combate, mapa e taverna', () {
    testWidgets('TelaCombate expõe rótulos semânticos nas barras e botões', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      try {
        final container = ProviderContainer(
          overrides: [
            recursosProvider.overrideWithValue(
              const Recursos(feiticoLivre: true),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.read(configProvider.notifier).definirReduzirMovimento(true);
        container
            .read(partidaProvider.notifier)
            .iniciarCombateFixo(semente: 42, andar: 2, pocoes: 1);

        final combate = container.read(partidaProvider.notifier).combateAtual!;

        await tester.pumpWidget(
          _enveloparTela(child: const TelaCombate(), container: container),
        );
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel(
            'Vida do monstro: ${combate.monstro.pv} de ${combate.monstro.pvMax}',
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(
            '${combate.heroi.criaturaAtiva.conteudo.nome}: ${combate.heroi.pv} de ${combate.heroi.pvMax}',
          ),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Investida'), findsOneWidget);
        expect(find.bySemanticsLabel('Defender'), findsOneWidget);
        expect(find.bySemanticsLabel('Item (1)'), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            'Feitiço Livre · ${combate.feiticosRestantes} de ${container.read(partidaProvider.notifier).totalFeiticosCombate}',
          ),
          findsOneWidget,
        );
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
      'NoSala expõe rótulo, papel de botão e tamanho ≥ 48 dp em todos os estados',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          const casos = <(Sala, EstadoNoSala, String, bool)>[
            (
              Sala(andar: 1, coluna: 0, tipo: TipoSala.combate),
              EstadoNoSala.alcancavel,
              'Combate, andar 1, alcançável',
              true,
            ),
            (
              Sala(andar: 2, coluna: 1, tipo: TipoSala.evento),
              EstadoNoSala.atual,
              'Evento, andar 2, sala atual',
              false,
            ),
            (
              Sala(andar: 3, coluna: 0, tipo: TipoSala.bau, resolvida: true),
              EstadoNoSala.feita,
              'Baú, andar 3, concluída',
              false,
            ),
            (
              Sala(andar: 8, coluna: 1, tipo: TipoSala.chefe),
              EstadoNoSala.bloqueada,
              'Chefe, andar 8, bloqueada',
              false,
            ),
          ];

          await tester.pumpWidget(
            _enveloparComponente(
              disableAnimations: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (sala, estado, _, ehBotao) in casos)
                    NoSala(
                      sala: sala,
                      estado: estado,
                      onTap: ehBotao ? () {} : null,
                    ),
                ],
              ),
            ),
          );
          await tester.pumpAndSettle();

          for (final (_, _, rotulo, ehBotao) in casos) {
            final finder = find.bySemanticsLabel(rotulo);
            expect(finder, findsOneWidget);
            final data = tester.getSemantics(finder).getSemanticsData();
            expect(data.flagsCollection.isButton, ehBotao);
            expect(data.flagsCollection.isEnabled == Tristate.isTrue, ehBotao);
            final tamanho = tester.getSize(finder);
            expect(tamanho.width, greaterThanOrEqualTo(Espaco.toqueMin));
            expect(tamanho.height, greaterThanOrEqualTo(Espaco.toqueMin));
          }
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets('TelaTaverna expõe rótulos semânticos nas ações principais', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      try {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        container.read(metaProvider.notifier).definirMeta(const Meta(ouro: 25));

        await tester.pumpWidget(
          _enveloparTela(
            child: const TelaTaverna(abaInicial: AbaTaverna.melhorias),
            container: container,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.bySemanticsLabel('Descer'), findsOneWidget);
        expect(find.bySemanticsLabel('Bestiário'), findsOneWidget);
        expect(
          find.bySemanticsLabel('Comprar Coração de Pedra por 20 de ouro'),
          findsOneWidget,
        );
        final noBracoForte = find.bySemanticsLabel(
          RegExp('^Braço Forte, nível 0 de '),
        );
        expect(noBracoForte, findsOneWidget);
        await tester.tap(noBracoForte);
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel('Comprar Braço Forte, faltam 5 de ouro'),
          findsOneWidget,
        );
      } finally {
        handle.dispose();
      }
    });
  });

  group('reduzirMovimento via MediaQuery e configProvider', () {
    for (final viaConfig in const [false, true]) {
      final modo = viaConfig
          ? 'configProvider.reduzirMovimento'
          : 'MediaQuery(disableAnimations: true)';

      ProviderContainer? criarContainer() {
        if (!viaConfig) {
          return null;
        }
        final container = ProviderContainer();
        container.read(configProvider.notifier).definirReduzirMovimento(true);
        return container;
      }

      testWidgets('DadoD20 sem giro e sem brilhos via $modo', (tester) async {
        final container = criarContainer();
        if (container != null) {
          addTearDown(container.dispose);
        }

        await tester.pumpWidget(
          _enveloparComponente(
            child: const DadoD20(),
            container: container,
            disableAnimations: !viaConfig,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Icone), findsOneWidget);
        expect(tester.widget<Icone>(find.byType(Icone)).nome, NomeIcone.d20);
        expect(
          find.byWidgetPredicate(
            (w) => w is TextoContornado && w.texto == 'O destino decide…',
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(DadoD20),
            matching: find.byType(CustomPaint),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(DadoD20),
            matching: find.byType(Transform),
          ),
          findsNothing,
        );
      });

      testWidgets(
        'MonstroMontado sem respiração/squash mas mantém flash branco via $modo',
        (tester) async {
          final container = criarContainer();
          if (container != null) {
            addTearDown(container.dispose);
          }
          final controlador = ControladorMonstro();
          addTearDown(controlador.dispose);

          final aparencia = monstroFixoConteudo.aparencia;

          await tester.pumpWidget(
            _enveloparComponente(
              child: MonstroMontado(
                aparencia: aparencia,
                controlador: controlador,
              ),
              container: container,
              disableAnimations: !viaConfig,
            ),
          );
          await tester.pumpAndSettle();

          Transform obterTransformPrincipal() {
            return tester.widget<Transform>(
              find
                  .descendant(
                    of: find.byType(MonstroMontado),
                    matching: find.byWidgetPredicate(
                      (w) =>
                          w is Transform &&
                          w.alignment == Alignment.bottomCenter,
                    ),
                  )
                  .first,
            );
          }

          final matrizAntes = obterTransformPrincipal().transform;
          expect(matrizAntes.storage[0], 1.0);
          expect(matrizAntes.storage[5], 1.0);

          controlador.golpe();
          await tester.pump();

          expect(
            find.descendant(
              of: find.byType(MonstroMontado),
              matching: find.byType(ColorFiltered),
            ),
            findsOneWidget,
          );

          await tester.pump(const Duration(milliseconds: 40));
          final matrizDuranteGolpe = obterTransformPrincipal().transform;
          expect(matrizDuranteGolpe.storage[0], 1.0);
          expect(matrizDuranteGolpe.storage[5], 1.0);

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

      testWidgets('BotoesCombate desliga pulso via $modo', (tester) async {
        final container = criarContainer();
        if (container != null) {
          addTearDown(container.dispose);
        }

        await tester.pumpWidget(
          _enveloparComponente(
            child: SizedBox(
              width: 320,
              child: BotoesCombate(
                pocoes: 1,
                feiticosRestantes: 2,
                totalFeiticos: 2,
                habilitado: true,
                reduzirMovimento: false,
                onAtacar: () {},
                onDefender: () {},
                onUsarPocao: () {},
                onAbrirFeitico: () {},
              ),
            ),
            container: container,
            disableAnimations: !viaConfig,
          ),
        );
        await tester.pumpAndSettle();

        final botaoFeitico = find.byWidgetPredicate(
          (w) =>
              w is Chunk && (w.semantica?.startsWith('Feitiço Livre') ?? false),
        );
        final transform = tester.widget<Transform>(
          find
              .ancestor(of: botaoFeitico, matching: find.byType(Transform))
              .first,
        );
        expect(transform.transform.storage[0], 1.0);
      });

      testWidgets('NoSala desliga pulso via $modo', (tester) async {
        final container = criarContainer();
        if (container != null) {
          addTearDown(container.dispose);
        }

        await tester.pumpWidget(
          _enveloparComponente(
            child: NoSala(
              sala: const Sala(andar: 1, coluna: 0, tipo: TipoSala.combate),
              estado: EstadoNoSala.alcancavel,
              onTap: () {},
            ),
            container: container,
            disableAnimations: !viaConfig,
          ),
        );
        await tester.pumpAndSettle();

        final transform = tester.widget<Transform>(
          find.descendant(
            of: find.byType(NoSala),
            matching: find.byType(Transform),
          ),
        );
        expect(transform.transform.storage[0], 1.0);
      });

      testWidgets('Raios não gira via $modo', (tester) async {
        final container = criarContainer();
        if (container != null) {
          addTearDown(container.dispose);
        }

        await tester.pumpWidget(
          _enveloparComponente(
            child: Raios(cor: Raridades.lendario.glow, girar: true),
            container: container,
            disableAnimations: !viaConfig,
          ),
        );
        await tester.pumpAndSettle();

        final antes = tester
            .widget<Transform>(
              find.descendant(
                of: find.byType(Raios),
                matching: find.byType(Transform),
              ),
            )
            .transform
            .storage[0];
        await tester.pump(Tempos.brilho);
        final depois = tester
            .widget<Transform>(
              find.descendant(
                of: find.byType(Raios),
                matching: find.byType(Transform),
              ),
            )
            .transform
            .storage[0];
        expect(depois, antes);
      });

      testWidgets('Tremor mantém deslocamento zero via $modo', (tester) async {
        final container = criarContainer();
        if (container != null) {
          addTearDown(container.dispose);
        }
        final controlador = ControladorTremor();
        addTearDown(controlador.dispose);

        await tester.pumpWidget(
          _enveloparComponente(
            child: Tremor(
              controlador: controlador,
              child: const SizedBox(width: 100, height: 100),
            ),
            container: container,
            disableAnimations: !viaConfig,
          ),
        );

        controlador.tremer(
          amplitude: Tremor.amplitudeCritico,
          duracao: Tempos.tremidaCritico,
        );
        await tester.pump(const Duration(milliseconds: 50));

        final transform = tester.widget<Transform>(
          find.descendant(
            of: find.byType(Tremor),
            matching: find.byType(Transform),
          ),
        );
        expect(transform.transform.getTranslation().x, 0.0);
        expect(transform.transform.getTranslation().y, 0.0);
      });
    }
  });
}
