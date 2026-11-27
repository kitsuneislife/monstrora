import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/app.dart';
import 'package:masmorra_viva/dados/save.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/servicos/musica.dart';

export 'app/app.dart' show MasmorraVivaApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configurarAudioDoJogo();
  final fallbackJson = await rootBundle.loadString('assets/fallback.json');
  final save = await Save.abrir();
  final metaInicial = save.carregarMeta();
  final partidaSalvaInicial = await save.carregarPartidaComFeiticos();
  runApp(
    ProviderScope(
      overrides: [
        fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
        saveProvider.overrideWithValue(save),
        metaInicialProvider.overrideWithValue(metaInicial),
        partidaSalvaInicialProvider.overrideWithValue(partidaSalvaInicial),
      ],
      child: const MasmorraVivaApp(),
    ),
  );
}
