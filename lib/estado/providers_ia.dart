import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/recursos.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/cliente_llm.dart';
import 'package:masmorra_viva/ia/cliente_openai_compat.dart';
import 'package:masmorra_viva/ia/config_ia.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ia/fonte_remota.dart';
import 'package:masmorra_viva/ia/log_ia.dart';

/// Controlador de debug que força o uso de [FonteLocal] mesmo com IA configurada.
class ForcarLocalController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Define explicitamente se o modo local forçado está ativo.
  void definir(bool valor) {
    state = valor;
  }

  /// Alterna o estado do modo local forçado.
  void alternar() {
    state = !state;
  }
}

/// Provider do histórico de telemetria das chamadas de IA.
final logIaProvider = Provider<LogIa>((ref) => LogIa());

/// Provider da configuração ativa de IA (sobrescrevível em testes).
final configIaProvider = Provider<ConfigIa>((ref) => ConfigIa.atual);

/// Provider do toggle de debug para forçar a fonte local.
final forcarLocalProvider = NotifierProvider<ForcarLocalController, bool>(
  ForcarLocalController.new,
);

/// Provider do conteúdo bruto de `assets/fallback.json` (sobrescrito no bootstrap).
final fallbackJsonInicialProvider = Provider<String>((ref) => '');

/// Provider da implementação offline [FonteLocal].
final fonteLocalProvider = Provider<FonteLocal>(
  (ref) => FonteLocal(
    ref.watch(fallbackJsonInicialProvider),
    Rng(DateTime.now().microsecondsSinceEpoch),
  ),
);

/// Provider do adaptador de cliente LLM ativo.
final clienteLlmProvider = Provider<ClienteLlm>(
  (ref) => ClienteOpenAiCompat(config: ref.watch(configIaProvider)),
);

/// Provider da [FonteConteudo] ativa: remota quando configurada e não forçada
/// para local; caso contrário, [FonteLocal].
final fonteConteudoProvider = Provider<FonteConteudo>((ref) {
  final iaRemota = ref.watch(recursosProvider.select((r) => r.iaRemota));
  final config = ref.watch(configIaProvider);
  final forcarLocal = ref.watch(forcarLocalProvider);
  final local = ref.watch(fonteLocalProvider);

  if (iaRemota && config.temConfig && !forcarLocal) {
    return FonteRemota(
      cliente: ref.watch(clienteLlmProvider),
      local: local,
      log: ref.watch(logIaProvider),
    );
  }

  return local;
});
