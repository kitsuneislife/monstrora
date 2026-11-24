import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/estado/config_controller.dart';

/// Serviço de feedback tátil (vibração) ligado a [configProvider].
class Vibracao {
  /// Cria o serviço de vibração com consulta dinâmica e callbacks injetáveis.
  Vibracao({
    required this.estaHabilitada,
    Future<void> Function()? leveFn,
    Future<void> Function()? forteFn,
  }) : _leveFn = leveFn ?? HapticFeedback.lightImpact,
       _forteFn = forteFn ?? HapticFeedback.heavyImpact;

  /// Consulta se a vibração está habilitada nas configurações.
  final bool Function() estaHabilitada;
  final Future<void> Function() _leveFn;
  final Future<void> Function() _forteFn;

  /// Dispara uma vibração leve (ex.: herói sofre dano).
  Future<void> leve() async {
    if (!estaHabilitada()) return;
    try {
      await _leveFn();
    } on Object {
      // Ignora falhas de plataforma (ex.: testes ou dispositivo sem háptico).
    }
  }

  /// Dispara uma vibração forte (ex.: golpe crítico).
  Future<void> forte() async {
    if (!estaHabilitada()) return;
    try {
      await _forteFn();
    } on Object {
      // Ignora falhas de plataforma (ex.: testes ou dispositivo sem háptico).
    }
  }
}

/// Provider global do serviço de vibração ligado a [configProvider].
final vibracaoProvider = Provider<Vibracao>(
  (ref) => Vibracao(estaHabilitada: () => ref.read(configProvider).vibracao),
);
