import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';

Widget _envolver({
  required Widget child,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  return MediaQuery(
    data: MediaQueryData(textScaler: textScaler),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: child),
    ),
  );
}

void main() {
  testWidgets('renderiza Stack com dois Text Fredoka 700, contorno e sombra', (
    tester,
  ) async {
    await tester.pumpWidget(
      _envolver(
        child: TextoContornado(
          'Atacar',
          contorno: Matizes.sky.edge,
          tamanho: 24,
          cor: CoresJogo.branco,
          alinhamento: TextAlign.center,
          maxLinhas: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );

    final textos = tester.widgetList<Text>(find.byType(Text)).toList();
    expect(textos, hasLength(2));

    final contornoText = textos[0];
    final preenchimentoText = textos[1];

    expect(contornoText.data, 'Atacar');
    expect(preenchimentoText.data, 'Atacar');
    expect(contornoText.textAlign, TextAlign.center);
    expect(preenchimentoText.textAlign, TextAlign.center);
    expect(contornoText.maxLines, 2);
    expect(preenchimentoText.maxLines, 2);
    expect(contornoText.overflow, TextOverflow.ellipsis);
    expect(preenchimentoText.overflow, TextOverflow.ellipsis);

    final estiloContorno = contornoText.style!;
    expect(estiloContorno.fontFamily, Fontes.display);
    expect(estiloContorno.fontWeight, FontWeight.w700);
    expect(estiloContorno.fontSize, 24);
    final paint = estiloContorno.foreground!;
    expect(paint.style, PaintingStyle.stroke);
    expect(paint.strokeJoin, StrokeJoin.round);
    expect(paint.strokeWidth, closeTo(24 * 0.16 * 2, 0.001));
    expect(paint.color.toARGB32(), Matizes.sky.edge.toARGB32());

    final estiloPreenchimento = preenchimentoText.style!;
    expect(estiloPreenchimento.fontFamily, Fontes.display);
    expect(estiloPreenchimento.fontWeight, FontWeight.w700);
    expect(estiloPreenchimento.fontSize, 24);
    expect(estiloPreenchimento.color, CoresJogo.branco);
    expect(estiloPreenchimento.shadows, hasLength(1));
    expect(estiloPreenchimento.shadows!.first.offset, const Offset(0, 2));
    expect(estiloPreenchimento.shadows!.first.color, Matizes.sky.edge);
  });

  testWidgets('limita textScaler do MediaQuery a no máximo 1,3x', (
    tester,
  ) async {
    await tester.pumpWidget(
      _envolver(
        textScaler: const TextScaler.linear(2.0),
        child: const TextoContornado('Masmorra', contorno: CoresJogo.tinta),
      ),
    );

    final textosClamped = tester.widgetList<Text>(find.byType(Text)).toList();
    expect(textosClamped[0].textScaler?.scale(20), closeTo(26.0, 0.001));
    expect(textosClamped[1].textScaler?.scale(20), closeTo(26.0, 0.001));

    final richTextsClamped = tester
        .widgetList<RichText>(find.byType(RichText))
        .toList();
    expect(richTextsClamped[0].textScaler.scale(20), closeTo(26.0, 0.001));
    expect(richTextsClamped[1].textScaler.scale(20), closeTo(26.0, 0.001));

    await tester.pumpWidget(
      _envolver(
        textScaler: const TextScaler.linear(1.1),
        child: const TextoContornado('Masmorra', contorno: CoresJogo.tinta),
      ),
    );

    final textosAbaixo = tester.widgetList<Text>(find.byType(Text)).toList();
    expect(textosAbaixo[0].textScaler?.scale(20), closeTo(22.0, 0.001));
    expect(textosAbaixo[1].textScaler?.scale(20), closeTo(22.0, 0.001));
  });

  testWidgets('reutiliza Paint quando texto muda sem alterar tamanho ou cor', (
    tester,
  ) async {
    await tester.pumpWidget(
      _envolver(
        child: TextoContornado(
          '10 / 20',
          contorno: Matizes.red.edge,
          tamanho: 18,
        ),
      ),
    );
    final paintInicial = tester
        .widgetList<Text>(find.byType(Text))
        .first
        .style!
        .foreground!;

    await tester.pumpWidget(
      _envolver(
        child: TextoContornado(
          '09 / 20',
          contorno: Matizes.red.edge,
          tamanho: 18,
        ),
      ),
    );
    final paintMesmoTamanhoECor = tester
        .widgetList<Text>(find.byType(Text))
        .first
        .style!
        .foreground!;
    expect(identical(paintInicial, paintMesmoTamanhoECor), isTrue);

    await tester.pumpWidget(
      _envolver(
        child: TextoContornado(
          '09 / 20',
          contorno: Matizes.gold.edge,
          tamanho: 24,
        ),
      ),
    );
    final paintAtualizado = tester
        .widgetList<Text>(find.byType(Text))
        .first
        .style!
        .foreground!;
    expect(identical(paintInicial, paintAtualizado), isFalse);
    expect(paintAtualizado.color.toARGB32(), Matizes.gold.edge.toARGB32());
    expect(paintAtualizado.strokeWidth, closeTo(24 * 0.16 * 2, 0.001));
  });

  testWidgets('não duplica semântica do texto para leitores de tela', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _envolver(
        child: TextoContornado('Equipar', contorno: Matizes.green.edge),
      ),
    );

    final semanticaFinder = find.bySemanticsLabel('Equipar');
    expect(semanticaFinder, findsOneWidget);
    expect(tester.getSemantics(semanticaFinder).label, 'Equipar');
    handle.dispose();
  });
}
