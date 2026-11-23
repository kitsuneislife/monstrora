import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/main.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';

void main() {
  testWidgets('Exibe o título Masmorra Viva na tela inicial', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: MasmorraVivaApp()));

    expect(
      find.byWidgetPredicate(
        (w) => w is TextoContornado && w.texto == 'Masmorra Viva',
      ),
      findsOneWidget,
    );
  });
}
