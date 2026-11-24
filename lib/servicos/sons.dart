import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/estado/config_controller.dart';

/// Efeitos sonoros do jogo mapeados para seus arquivos em `assets/sfx/`.
enum EfeitoSonoro {
  clique('sfx/clique.ogg'),
  golpe('sfx/golpe.ogg'),
  critico('sfx/critico.ogg'),
  moeda('sfx/moeda.ogg'),
  bau('sfx/bau.ogg'),
  lendario('sfx/lendario.ogg'),
  derrota('sfx/derrota.ogg');

  const EfeitoSonoro(this.caminhoAsset);

  /// Caminho relativo dentro de `assets/` usado por [AssetSource].
  final String caminhoAsset;
}

/// Contrato mínimo de um reprodutor de áudio curto injetável para testes.
abstract interface class ReprodutorSom {
  /// Pré-carrega o asset identificado por [caminhoAsset].
  Future<void> precarregar(String caminhoAsset);

  /// Interrompe qualquer reprodução ativa neste canal.
  Future<void> parar();

  /// Reproduz o asset identificado por [caminhoAsset].
  Future<void> tocar(String caminhoAsset);

  /// Libera os recursos nativos do reprodutor.
  Future<void> descartar();
}

class _ReprodutorAudioPlayer implements ReprodutorSom {
  AudioPlayer? _player;
  bool _configurado = false;

  AudioPlayer _obterPlayer() => _player ??= AudioPlayer();

  Future<void> _garantirConfigurado() async {
    if (_configurado) return;
    final player = _obterPlayer();
    await player.setPlayerMode(PlayerMode.lowLatency);
    await player.setReleaseMode(ReleaseMode.stop);
    _configurado = true;
  }

  @override
  Future<void> precarregar(String caminhoAsset) async {
    await _garantirConfigurado();
    await _obterPlayer().setSourceAsset(caminhoAsset);
  }

  @override
  Future<void> parar() async {
    await _player?.stop();
  }

  @override
  Future<void> tocar(String caminhoAsset) async {
    await _garantirConfigurado();
    await _obterPlayer().play(AssetSource(caminhoAsset));
  }

  @override
  Future<void> descartar() async {
    final player = _player;
    _player = null;
    _configurado = false;
    if (player != null) {
      await player.dispose();
    }
  }
}

/// Serviço de efeitos sonoros com pool fixo e respeito a [configProvider].
class Sons {
  /// Cria o serviço de sons com consulta dinâmica de habilitação e pool fixo.
  Sons({
    required this.estaHabilitada,
    List<ReprodutorSom>? pool,
    int tamanhoPool = 4,
  }) : assert(tamanhoPool > 0, 'tamanhoPool deve ser maior que zero'),
       _pool =
           pool ??
           List<ReprodutorSom>.generate(
             tamanhoPool,
             (_) => _ReprodutorAudioPlayer(),
             growable: false,
           );

  /// Consulta se os efeitos sonoros estão habilitados nas configurações.
  final bool Function() estaHabilitada;
  final List<ReprodutorSom> _pool;

  int _indiceAtual = 0;
  bool _precarregado = false;
  bool _descartado = false;

  /// Pré-carrega os efeitos sonoros no pool sem propagar falhas de plataforma.
  Future<void> precarregar() async {
    if (_descartado || _precarregado || _pool.isEmpty) return;
    _precarregado = true;

    for (var i = 0; i < EfeitoSonoro.values.length; i++) {
      final efeito = EfeitoSonoro.values[i];
      final reprodutor = _pool[i % _pool.length];
      try {
        await reprodutor.precarregar(efeito.caminhoAsset);
      } on Object {
        // Ignora falhas de plataforma (ex.: testes sem plugin nativo).
      }
    }
  }

  /// Reproduz [efeito] no próximo canal livre do pool se o som estiver ativo.
  Future<void> tocar(EfeitoSonoro efeito) async {
    if (_descartado || !estaHabilitada() || _pool.isEmpty) return;

    if (!_precarregado) {
      await precarregar();
    }

    final reprodutor = _pool[_indiceAtual];
    _indiceAtual = (_indiceAtual + 1) % _pool.length;

    try {
      await reprodutor.parar();
      await reprodutor.tocar(efeito.caminhoAsset);
    } on Object {
      // Ignora falhas de plataforma para não interromper o jogo.
    }
  }

  /// Libera todos os reprodutores do pool com segurança.
  Future<void> descartar() async {
    if (_descartado) return;
    _descartado = true;

    for (final reprodutor in _pool) {
      try {
        await reprodutor.descartar();
      } on Object {
        // Ignora falhas de plataforma ao encerrar.
      }
    }
  }
}

/// Provider global do serviço de efeitos sonoros ligado a [configProvider].
final sonsProvider = Provider<Sons>((ref) {
  final sons = Sons(estaHabilitada: () => ref.read(configProvider).som);
  ref.onDispose(() => unawaited(sons.descartar()));
  return sons;
});
