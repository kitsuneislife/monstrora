import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/app.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';

export 'app/app.dart' show MasmorraVivaApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final fallbackJson = await rootBundle.loadString('assets/fallback.json');
  runApp(
    ProviderScope(
      overrides: [fallbackJsonInicialProvider.overrideWithValue(fallbackJson)],
      child: const MasmorraVivaApp(),
    ),
  );
}
