import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Exibe o título Masmorra Viva na tela inicial', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: MasmorraVivaApp()));

    expect(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Masmorra Viva',
      ),
      findsOneWidget,
    );
    // Deixa as animações de entrada com atraso terminarem.
    await tester.pump(const Duration(seconds: 1));
  });
}
