import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';

void main() {
  test('todos os 28 ícones existem no disco com viewBox 64x64 válido', () {
    expect(NomeIcone.values, hasLength(29));

    for (final nome in NomeIcone.values) {
      expect(nome.caminho, 'assets/icones/${nome.name}.svg');
      final arquivo = File(nome.caminho);
      expect(arquivo.existsSync(), isTrue, reason: 'Falta ${nome.caminho}');

      final conteudo = arquivo.readAsStringSync();
      expect(conteudo, contains('<svg'));
      expect(conteudo, contains('viewBox="0 0 64 64"'));
      expect(conteudo, contains('#0e1b4a'));
      expect(conteudo, isNot(contains('#000000')));
      expect(conteudo, isNot(contains('<text')));
    }
  });

  testWidgets('todos os SVGs compilam e renderizam sem erro no widget Icone', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final nome in NomeIcone.values) {
        final conteudo = File(nome.caminho).readAsStringSync();
        final pictureInfo = await vg.loadPicture(
          SvgStringLoader(conteudo),
          null,
        );
        expect(
          pictureInfo.size,
          const Size(64, 64),
          reason: '${nome.caminho} deve ter viewBox 64x64',
        );
        pictureInfo.picture.dispose();
      }
    });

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
    expect(find.byType(SvgPicture), findsNWidgets(NomeIcone.values.length));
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
