import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/main.dart';

void main() {
  testWidgets('Exibe o título Masmorra Viva na tela inicial', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MasmorraVivaApp());

    expect(find.text('Masmorra Viva'), findsOneWidget);
  });
}
