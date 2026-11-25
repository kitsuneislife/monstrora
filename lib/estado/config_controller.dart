import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';

/// Controla as preferências de acessibilidade e feedback do jogo.
class ConfigController extends Notifier<ConfigJogo> {
  @override
  ConfigJogo build() => const ConfigJogo();

  /// Ativa ou desativa a redução de animações e efeitos de tela.
  void definirReduzirMovimento(bool valor) {
    state = state.copyWith(reduzirMovimento: valor);
  }

  /// Ativa ou desativa os efeitos sonoros.
  void definirSom(bool valor) {
    state = state.copyWith(som: valor);
  }

  /// Ativa ou desativa a música de fundo.
  void definirMusica(bool valor) {
    state = state.copyWith(musica: valor);
  }

  /// Ativa ou desativa o feedback tátil.
  void definirVibracao(bool valor) {
    state = state.copyWith(vibracao: valor);
  }

  /// Ativa ou desativa a leitura em voz das falas do chefe.
  void definirVoz(bool valor) {
    state = state.copyWith(voz: valor);
  }

  /// Substitui todas as configurações de uma vez.
  void definirConfig(ConfigJogo novaConfig) {
    state = novaConfig;
  }
}

/// Provider global das configurações de acessibilidade e áudio.
final configProvider = NotifierProvider<ConfigController, ConfigJogo>(
  ConfigController.new,
);
