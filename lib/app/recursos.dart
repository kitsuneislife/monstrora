import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Flags de recursos para congelar ou habilitar funcionalidades na UI e nos providers.
class Recursos {
  /// Cria a configuração imutável de flags de recursos.
  const Recursos({
    this.feiticoLivre = false,
    this.iaRemota = false,
  });

  /// Controla se o Feitiço Livre aparece na UI (combate, Taverna e fim).
  final bool feiticoLivre;

  /// Controla se a IA remota (`FonteRemota`) e sua tela de depuração estão ativas.
  final bool iaRemota;
}

/// Provider com as flags ativas de recursos do aplicativo.
final recursosProvider = Provider<Recursos>((ref) => const Recursos());
