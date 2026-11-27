import 'dart:async';

import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';

/// Configuração global dos testes: a estampa do fundo fica parada para que
/// `pumpAndSettle` não espere por uma animação sem fim.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  FundoMasmorra.animado = false;
  await testMain();
}
