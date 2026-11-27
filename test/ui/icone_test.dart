import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';

void main() {
  test('todos os 31 ícones existem no disco como WebP', () {
    expect(NomeIcone.values, hasLength(31));

    for (final nome in NomeIcone.values) {
      expect(nome.caminho, 'assets/icones/${nome.name}.webp');
      final arquivo = File(nome.caminho);
      expect(arquivo.existsSync(), isTrue, reason: 'Falta ${nome.caminho}');
      final bytes = arquivo.readAsBytesSync();
      // Cabeçalho RIFF....WEBP.
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP');
    }
  });

  testWidgets('todos os ícones renderizam sem erro no widget Icone', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Wrap(
          children: [for (final nome in NomeIcone.values) Icone(nome)],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(Icone), findsNWidgets(NomeIcone.values.length));
    expect(find.byType(Image), findsNWidgets(NomeIcone.values.length));
  });

  testWidgets('Icone respeita tamanho e semântica', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            Icone(NomeIcone.atacar, tamanho: 48, semantica: 'Atacar'),
            Icone(NomeIcone.ouro),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getSize(
        find.byWidgetPredicate((w) => w is Icone && w.tamanho == 48),
      ),
      const Size(48, 48),
    );
    expect(
      tester.getSize(
        find.byWidgetPredicate((w) => w is Icone && w.tamanho == 24),
      ),
      const Size(24, 24),
    );
    expect(find.bySemanticsLabel('Atacar'), findsOneWidget);
  });
}
