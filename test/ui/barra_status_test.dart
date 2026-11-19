import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/ui/kit/barra_status.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

Widget _envelopar(
  Widget child, {
  bool animacoesDesligadas = false,
  TextScaler escalaTexto = TextScaler.noScaling,
}) {
  return MaterialApp(
    theme: criarTemaMasmorra(),
    home: MediaQuery(
      data: MediaQueryData(
        disableAnimations: animacoesDesligadas,
        textScaler: escalaTexto,
      ),
      child: Center(child: SizedBox(width: 240, child: child)),
    ),
  );
}

Finder _encontrarTextoContornado(String texto) {
  return find.byWidgetPredicate(
    (widget) => widget is TextoContornado && widget.texto == texto,
    description: 'TextoContornado("$texto")',
  );
}

List<FractionallySizedBox> _faixas(WidgetTester tester) {
  return tester
      .widgetList<FractionallySizedBox>(
        find.descendant(
          of: find.byType(BarraStatus),
          matching: find.byType(FractionallySizedBox),
        ),
      )
      .toList();
}

void main() {
  testWidgets('exibe rotulo semantico exato e texto formatado', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _envelopar(const BarraStatus(valor: 22, maximo: 30)),
      );

      expect(_encontrarTextoContornado('22 / 30'), findsOneWidget);
      expect(find.text('22 / 30'), findsNWidgets(2));
      expect(find.bySemanticsLabel('Vida: 22 de 30'), findsOneWidget);

      final semantica = tester.getSemantics(find.byType(BarraStatus));
      expect(semantica.label, 'Vida: 22 de 30');
    } finally {
      handle.dispose();
    }
  });

  testWidgets('limita valores acima do maximo, negativos e maximo invalido', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _envelopar(
          const BarraStatus(
            valor: 45,
            maximo: 30,
            rotulo: 'Escudo',
            matiz: Matizes.sky,
          ),
        ),
      );

      expect(_encontrarTextoContornado('30 / 30'), findsOneWidget);
      expect(find.bySemanticsLabel('Escudo: 30 de 30'), findsOneWidget);

      final faixasAcima = _faixas(tester);
      expect(faixasAcima, hasLength(2));
      expect(faixasAcima[0].widthFactor, 1.0);
      expect(faixasAcima[1].widthFactor, 1.0);

      await tester.pumpWidget(
        _envelopar(const BarraStatus(valor: -8, maximo: 30)),
      );
      await tester.pumpAndSettle();

      expect(_encontrarTextoContornado('0 / 30'), findsOneWidget);
      expect(find.bySemanticsLabel('Vida: 0 de 30'), findsOneWidget);

      await tester.pumpWidget(
        _envelopar(const BarraStatus(valor: 10, maximo: 0)),
      );
      await tester.pumpAndSettle();

      expect(_encontrarTextoContornado('0 / 0'), findsOneWidget);
      expect(find.bySemanticsLabel('Vida: 0 de 0'), findsOneWidget);

      final faixasZero = _faixas(tester);
      expect(faixasZero[0].widthFactor, 0.0);
      expect(faixasZero[1].widthFactor, 0.0);
    } finally {
      handle.dispose();
    }
  });

  testWidgets(
    'ao diminuir anima preenchimento antes do rastro e estabiliza em ate 750 ms',
    (tester) async {
      await tester.pumpWidget(
        _envelopar(const BarraStatus(valor: 30, maximo: 30)),
      );

      await tester.pumpWidget(
        _envelopar(const BarraStatus(valor: 15, maximo: 30)),
      );
      await tester.pump();

      expect(_encontrarTextoContornado('15 / 30'), findsOneWidget);

      // Após Tempos.barraValor (250 ms), preenchimento já caiu para 0,5 e o
      // rastro claro ainda permanece em 1,0 antes de cair.
      await tester.pump(Tempos.barraValor);
      final faixasEm250 = _faixas(tester);
      expect(faixasEm250[0].widthFactor, closeTo(1.0, 0.001));
      expect(faixasEm250[1].widthFactor, closeTo(0.5, 0.001));

      // No meio do rastro (250 + 250 = 500 ms), rastro já está caindo.
      await tester.pump(const Duration(milliseconds: 250));
      final faixasEm500 = _faixas(tester);
      expect(faixasEm500[0].widthFactor, lessThan(1.0));
      expect(faixasEm500[0].widthFactor, greaterThan(0.5));
      expect(faixasEm500[1].widthFactor, closeTo(0.5, 0.001));

      // Ao completar os 500 ms restantes (total 750 ms), ambos estão em 0,5.
      await tester.pump(const Duration(milliseconds: 250));
      final faixasEm750 = _faixas(tester);
      expect(faixasEm750[0].widthFactor, closeTo(0.5, 0.001));
      expect(faixasEm750[1].widthFactor, closeTo(0.5, 0.001));

      await tester.pumpAndSettle();

      // Verifica um segundo decréscimo completo apenas com pumpAndSettle.
      await tester.pumpWidget(
        _envelopar(const BarraStatus(valor: 6, maximo: 30)),
      );
      final quadros = await tester.pumpAndSettle();
      expect(quadros, greaterThan(1));

      final faixasFinais = _faixas(tester);
      expect(faixasFinais[0].widthFactor, closeTo(0.2, 0.001));
      expect(faixasFinais[1].widthFactor, closeTo(0.2, 0.001));
    },
  );

  testWidgets(
    'ao aumentar atualiza preenchimento e rastro juntos diretamente',
    (tester) async {
      await tester.pumpWidget(
        _envelopar(const BarraStatus(valor: 10, maximo: 40)),
      );

      await tester.pumpWidget(
        _envelopar(const BarraStatus(valor: 30, maximo: 40)),
      );
      await tester.pump();

      expect(_encontrarTextoContornado('30 / 40'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 125));
      final faixasMeio = _faixas(tester);
      expect(
        faixasMeio[0].widthFactor,
        closeTo(faixasMeio[1].widthFactor!, 0.001),
      );
      expect(faixasMeio[1].widthFactor, greaterThan(0.25));
      expect(faixasMeio[1].widthFactor, lessThan(0.75));

      await tester.pumpAndSettle();
      final faixasFinais = _faixas(tester);
      expect(faixasFinais[0].widthFactor, closeTo(0.75, 0.001));
      expect(faixasFinais[1].widthFactor, closeTo(0.75, 0.001));
    },
  );

  testWidgets('renderiza marcas divisórias verticais nas frações informadas', (
    tester,
  ) async {
    await tester.pumpWidget(
      _envelopar(const BarraStatus(valor: 24, maximo: 40, marcas: [0.6, 0.25])),
    );

    final marcasPaint = find.descendant(
      of: find.byType(BarraStatus),
      matching: find.byType(CustomPaint),
    );
    expect(marcasPaint, findsOneWidget);

    final tamanho = tester.getSize(marcasPaint);
    expect(tamanho.width, closeTo(240 - Contornos.md * 2, 0.01));
    expect(
      tester.renderObject(marcasPaint),
      paints
        ..line(
          p1: Offset(tamanho.width * 0.6, 0),
          p2: Offset(tamanho.width * 0.6, tamanho.height),
        )
        ..line(
          p1: Offset(tamanho.width * 0.25, 0),
          p2: Offset(tamanho.width * 0.25, tamanho.height),
        ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('respeita reduzir movimento e escala de texto sem overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      _envelopar(
        const BarraStatus(valor: 30, maximo: 30),
        animacoesDesligadas: true,
        escalaTexto: const TextScaler.linear(1.5),
      ),
    );

    await tester.pumpWidget(
      _envelopar(
        const BarraStatus(valor: 12, maximo: 30),
        animacoesDesligadas: true,
        escalaTexto: const TextScaler.linear(1.5),
      ),
    );
    await tester.pump();

    final faixas = _faixas(tester);
    expect(faixas[0].widthFactor, closeTo(0.4, 0.001));
    expect(faixas[1].widthFactor, closeTo(0.4, 0.001));
    expect(tester.takeException(), isNull);
  });
}
