import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/ui/kit/barra_status.dart';
import 'package:masmorra_viva/ui/kit/barra_topo.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fita.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/pilula_moeda.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/debug/vitrine_kit.dart';
import 'package:material_ui/material_ui.dart';

/// Decodifica as imagens da árvore (ícones e sprites) para o golden mostrá-las.
Future<void> _carregarImagens(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final elemento in find.byType(Image).evaluate()) {
      await precacheImage((elemento.widget as Image).image, elemento);
    }
  });
  await tester.pumpAndSettle();
}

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

void _configurarTela(WidgetTester tester, Size tamanho) {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _enveloparParaGolden(Widget child, Size tamanho) {
  return MediaQuery(
    data: MediaQueryData(size: tamanho),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: DefaultTextStyle(
        style: const TextStyle(
          fontFamily: Fontes.texto,
          fontSize: 15,
          color: CoresJogo.tinta,
          decoration: TextDecoration.none,
        ),
        child: Center(child: child),
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _carregarFontesReais();
  });

  group('Goldens do kit visual', () {
    testWidgets('Chunk nos estados normal, pressionado e desabilitado', (
      tester,
    ) async {
      const tamanho = Size(540, 140);
      _configurarTela(tester, tamanho);
      final chaveGolden = GlobalKey();

      await tester.pumpWidget(
        _enveloparParaGolden(
          RepaintBoundary(
            key: chaveGolden,
            child: ColoredBox(
              color: CoresJogo.noiteBase,
              child: Padding(
                padding: const EdgeInsets.all(Espaco.s5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Chunk(
                      key: const Key('chunk-normal'),
                      matiz: Matizes.sky,
                      onTap: () {},
                      child: TextoContornado(
                        'Normal',
                        contorno: Matizes.sky.edge,
                        tamanho: 16,
                      ),
                    ),
                    const SizedBox(width: Espaco.s4),
                    Chunk(
                      key: const Key('chunk-pressionado'),
                      matiz: Matizes.green,
                      onTap: () {},
                      child: TextoContornado(
                        'Pressionado',
                        contorno: Matizes.green.edge,
                        tamanho: 16,
                      ),
                    ),
                    const SizedBox(width: Espaco.s4),
                    Chunk(
                      key: const Key('chunk-desabilitado'),
                      matiz: Matizes.red,
                      habilitado: false,
                      onTap: () {},
                      child: TextoContornado(
                        'Desabilitado',
                        contorno: Matizes.desabilitado.edge,
                        tamanho: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          tamanho,
        ),
      );

      final gesto = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('chunk-pressionado'))),
      );
      await tester.pump();
      await tester.pump(Tempos.toque);

      final pressionadoContainer = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byKey(const Key('chunk-pressionado')),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(pressionadoContainer.transform!.getTranslation().y, Lip.md);

      await expectLater(
        find.byKey(chaveGolden),
        matchesGoldenFile('goldens/chunk_estados.png'),
      );

      await gesto.up();
      await tester.pumpAndSettle();
    });

    testWidgets('Painel com título colorido sobre FundoMasmorra', (
      tester,
    ) async {
      const tamanho = Size(440, 280);
      _configurarTela(tester, tamanho);
      final chaveGolden = GlobalKey();

      await tester.pumpWidget(
        _enveloparParaGolden(
          RepaintBoundary(
            key: chaveGolden,
            child: const SizedBox(
              width: 440,
              height: 280,
              child: FundoMasmorra(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(Espaco.s6),
                    child: Painel(
                      titulo: 'Oráculo da masmorra',
                      matizTitulo: Matizes.purple,
                      child: Text(
                        'O guardião observa cada passo seu na penumbra.',
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          tamanho,
        ),
      );

      await expectLater(
        find.byKey(chaveGolden),
        matchesGoldenFile('goldens/painel_fundo.png'),
      );
    });

    testWidgets('BarraStatus com valor/máximo e marcas de chefe', (
      tester,
    ) async {
      const tamanho = Size(440, 170);
      _configurarTela(tester, tamanho);
      final chaveGolden = GlobalKey();

      await tester.pumpWidget(
        _enveloparParaGolden(
          RepaintBoundary(
            key: chaveGolden,
            child: const ColoredBox(
              color: CoresJogo.noiteBase,
              child: Padding(
                padding: EdgeInsets.all(Espaco.s5),
                child: SizedBox(
                  width: 400,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BarraStatus(
                        valor: 22,
                        maximo: 30,
                        matiz: Matizes.green,
                        rotulo: 'Vida do herói',
                      ),
                      SizedBox(height: Espaco.s4),
                      BarraStatus(
                        valor: 78,
                        maximo: 120,
                        matiz: Matizes.red,
                        rotulo: 'Vida do chefe',
                        marcas: [0.6, 0.25],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          tamanho,
        ),
      );

      await expectLater(
        find.byKey(chaveGolden),
        matchesGoldenFile('goldens/barra_status.png'),
      );
    });

    testWidgets('BarraTopo com equipe cheia e com uma criatura', (
      tester,
    ) async {
      const tamanho = Size(375, 200);
      _configurarTela(tester, tamanho);
      final chaveGolden = GlobalKey();
      const cheia = Heroi(
        equipe: [
          Criatura(conteudo: inicialFogo, pv: 9, nivel: 3),
          Criatura(conteudo: inicialGelo, pv: 30, nivel: 4, evoluida: true),
          Criatura(conteudo: inicialTerra, pv: 0, nivel: 2),
        ],
        ativa: 1,
        iscas: 2,
        pocoes: 0,
      );
      const sozinha = Heroi(iscas: 3, pocoes: 1);

      await tester.pumpWidget(
        _enveloparParaGolden(
          RepaintBoundary(
            key: chaveGolden,
            child: ColoredBox(
              color: CoresJogo.noiteTopo,
              child: SizedBox(
                width: 375,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BarraTopo(
                      heroi: cheia,
                      ouro: 1280,
                      aoAbrirMochila: () {},
                      reduzirMovimento: true,
                    ),
                    const SizedBox(height: Espaco.s4),
                    const BarraTopo(
                      heroi: sozinha,
                      ouro: 0,
                      reduzirMovimento: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
          tamanho,
        ),
      );
      await tester.pumpAndSettle();
      await _carregarImagens(tester);

      expect(
        find.bySemanticsLabel(RegExp(r'Geada, nível 4, .*ativa')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'Pedregulho, nível 2, desmaiada')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Espaço livre na equipe'), findsNWidgets(2));
      expect(find.bySemanticsLabel('2 iscas, 0 poções'), findsOneWidget);

      await expectLater(
        find.byKey(chaveGolden),
        matchesGoldenFile('goldens/barra_topo.png'),
      );
    });
  });

  group('VitrineKit smoke tests', () {
    testWidgets(
      'renderiza todas as seções, interações, raridades e 28 ícones sem erro',
      (tester) async {
        _configurarTela(tester, const Size(400, 840));

        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: criarTemaMasmorra(),
            home: const VitrineKit(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        // Chunks de todos os matizes + desabilitado (mais botões de ação).
        for (final rotulo in const [
          'Céu',
          'Verde',
          'Vermelho',
          'Ouro',
          'Roxo',
          'Rosa',
          'Laranja',
          'Marinho',
          'Nuvem',
          'Desabilitado',
        ]) {
          expect(find.text(rotulo), findsWidgets);
        }

        // TextoContornado sobre sky.base, Painel, Fita e Selos.
        expect(find.text('Masmorra Viva'), findsWidgets);
        expect(find.text('Diário da masmorra'), findsOneWidget);
        expect(find.byType(Fita), findsOneWidget);
        expect(find.byType(Selo), findsWidgets);
        expect(find.text('fraca a fogo'), findsWidgets);
        expect(find.text('atordoar'), findsWidgets);

        // Todas as 5 raridades escritas e modos completo/compacto.
        final cartas = tester.widgetList<ItemCard>(find.byType(ItemCard));
        expect(cartas, hasLength(10));
        expect(cartas.where((c) => !c.compacto), hasLength(5));
        expect(cartas.where((c) => c.compacto), hasLength(5));
        for (final raridade in const [
          'Comum',
          'Incomum',
          'Raro',
          'Épico',
          'Lendário',
        ]) {
          expect(find.text(raridade), findsWidgets);
        }

        // Todos os 31 ícones carregam e renderizam.
        expect(NomeIcone.values, hasLength(31));
        for (final nome in NomeIcone.values) {
          expect(
            find.byWidgetPredicate((w) => w is Icone && w.nome == nome),
            findsAtLeastNWidgets(1),
            reason: 'Falta o ícone ${nome.name} na vitrine',
          );
        }
        expect(
          find.descendant(of: find.byType(Icone), matching: find.byType(Image)),
          findsAtLeastNWidgets(NomeIcone.values.length),
        );

        // Interação da BarraStatus (dano e cura).
        expect(find.text('22 / 30'), findsWidgets);
        await tester.ensureVisible(find.byKey(VitrineKit.chaveDanoHeroi));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(VitrineKit.chaveDanoHeroi));
        await tester.pumpAndSettle();
        expect(find.text('17 / 30'), findsWidgets);

        await tester.ensureVisible(find.byKey(VitrineKit.chaveCurarHeroi));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(VitrineKit.chaveCurarHeroi));
        await tester.pumpAndSettle();
        expect(find.text('22 / 30'), findsWidgets);

        // Interação da PilulaMoeda (+10).
        expect(
          tester.widget<PilulaMoeda>(find.byType(PilulaMoeda)).valor,
          1280,
        );
        await tester.ensureVisible(find.byKey(VitrineKit.chaveSomarOuro));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(VitrineKit.chaveSomarOuro));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(
          tester.widget<PilulaMoeda>(find.byType(PilulaMoeda)).valor,
          1290,
        );
        expect(find.text('1.290'), findsWidgets);

        // Interação do Toast: abre, aparece e some sem vazar timer.
        await tester.ensureVisible(find.byKey(VitrineKit.chaveTestarToast));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(VitrineKit.chaveTestarToast));
        await tester.pump();
        await tester.pump(Tempos.pop);
        expect(find.text('Aviso exibido com sucesso.'), findsWidgets);

        await tester.pump(Tempos.toastVisivel);
        await tester.pumpAndSettle();
        expect(find.text('Aviso exibido com sucesso.'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
