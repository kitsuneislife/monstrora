import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:material_ui/material_ui.dart';

/// Widget raiz da aplicação com tema oficial e navegação linear simples.
class MasmorraVivaApp extends StatelessWidget {
  /// Cria o app iniciando na [rotaInicial] informada.
  const MasmorraVivaApp({super.key, this.rotaInicial = Rotas.inicio});

  /// Nome da rota exibida ao abrir o aplicativo.
  final String rotaInicial;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Masmorra Viva',
      debugShowCheckedModeBanner: false,
      theme: criarTemaMasmorra(),
      initialRoute: rotaInicial,
      onGenerateRoute: gerarRota,
    );
  }
}
