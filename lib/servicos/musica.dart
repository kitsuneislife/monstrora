import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/estado/config_controller.dart';

/// Faixas de música de fundo, em `assets/musica/` (ver o README de lá).
enum Trilha {
  menu('musica/menu.m4a'),
  exploracao('musica/exploracao.m4a'),
  fogueira('musica/fogueira.m4a'),
  batalha('musica/batalha.m4a'),
  chefe('musica/chefe.m4a');

  const Trilha(this.caminhoAsset);

  /// Caminho relativo dentro de `assets/` usado por [AssetSource].
  final String caminhoAsset;
}

/// Faz os players do jogo misturarem o som em vez de disputar o foco de
/// áudio. No Android cada `AudioPlayer` pedia foco exclusivo ao tocar, e o
/// primeiro efeito sonoro (ou o outro canal da transição) tirava o foco da
/// música, que o plugin pausava para sempre. Vale para os players criados
/// depois, então roda no `main` antes do app. A web não tem foco de áudio.
Future<void> configurarAudioDoJogo() async {
  if (kIsWeb) return;
  try {
    await AudioPlayer.global.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
  } on Object {
    // Sem plugin (testes) o jogo segue; só perde a garantia de mistura.
  }
}

/// Canal de música em loop, injetável para testes.
abstract interface class ReprodutorMusica {
  /// Começa a tocar [caminhoAsset] em loop no [volume] inicial (0 a 1).
  Future<void> tocarEmLoop(String caminhoAsset, double volume);

  /// Ajusta o volume do canal (0 a 1).
  Future<void> definirVolume(double volume);

  /// Interrompe o canal.
  Future<void> parar();

  /// Libera os recursos nativos do canal.
  Future<void> descartar();
}

class _ReprodutorAudioPlayer implements ReprodutorMusica {
  AudioPlayer? _player;

  AudioPlayer get _obter => _player ??= AudioPlayer();

  @override
  Future<void> tocarEmLoop(String caminhoAsset, double volume) async {
    final player = _obter;
    await player.setReleaseMode(ReleaseMode.loop);
    await player.play(AssetSource(caminhoAsset), volume: volume);
  }

  @override
  Future<void> definirVolume(double volume) async {
    await _player?.setVolume(volume);
  }

  @override
  Future<void> parar() async {
    await _player?.stop();
  }

  @override
  Future<void> descartar() async {
    final player = _player;
    _player = null;
    await player?.dispose();
  }
}

/// Música de fundo com dois canais e transição cruzada entre as faixas.
///
/// Quem chama só diz qual [Trilha] deseja ([tocar]); o serviço reconcilia
/// numa fila, então trocas rápidas de tela terminam sempre na última faixa
/// pedida. Falhas de plataforma (testes sem plugin, autoplay bloqueado na
/// web) são engolidas e a faixa é tentada de novo em [retomar].
///
/// Com [exigeGesto] (web), nenhum canal é tocado, nem criado, antes de
/// [liberar]: o `AudioContext` do player web nasce suspenso se for criado
/// antes de um toque, e no celular a música nunca começava.
class Musica {
  /// Cria o serviço; [canais] permite injetar dois reprodutores falsos.
  Musica({
    required this.estaHabilitada,
    List<ReprodutorMusica>? canais,
    this.duracaoTransicao = const Duration(milliseconds: 1600),
    this.volumeMaximo = 0.5,
    this.limiteInicio,
    bool exigeGesto = false,
  }) : _liberada = !exigeGesto,
       assert(canais == null || canais.length == 2, 'são dois canais'),
       _canais = canais ?? [_ReprodutorAudioPlayer(), _ReprodutorAudioPlayer()];

  /// Consulta se a música está ligada nas configurações.
  final bool Function() estaHabilitada;

  /// Duração da transição cruzada entre duas faixas.
  final Duration duracaoTransicao;

  /// Volume da faixa em primeiro plano, abaixo dos efeitos sonoros.
  final double volumeMaximo;

  /// Tempo máximo para um canal começar a tocar; passou disso, conta como
  /// falha para a fila nunca ficar presa numa promessa pendente do navegador.
  /// `null` espera sem limite.
  final Duration? limiteInicio;

  static const _passo = Duration(milliseconds: 50);

  final List<ReprodutorMusica> _canais;
  final List<double> _volumes = [0, 0];
  int _ativo = 0;
  Trilha? _tocando;
  Trilha? _desejada;
  bool _emPrimeiroPlano = true;
  bool _liberada;
  bool _descartado = false;
  Timer? _fade;
  Future<void> _fila = Future.value();

  /// Faixa que está soando agora, ou `null` em silêncio.
  Trilha? get tocando => _tocando;

  /// Pede a faixa [trilha]; `null` silencia com transição.
  Future<void> tocar(Trilha? trilha) {
    _desejada = trilha;
    return _reconciliar();
  }

  /// Tenta de novo a faixa desejada (após um toque, ou ao religar a música).
  Future<void> retomar() => _reconciliar();

  /// Marca que houve um gesto do usuário e tenta tocar a faixa desejada.
  Future<void> liberar() {
    _liberada = true;
    return _reconciliar();
  }

  /// Corta a música na hora ao ir para segundo plano e volta com transição.
  Future<void> definirPrimeiroPlano({required bool ativo}) {
    _emPrimeiroPlano = ativo;
    return _reconciliar(imediato: !ativo);
  }

  /// Libera os dois canais.
  Future<void> descartar() async {
    if (_descartado) return;
    _descartado = true;
    _cancelarFade();
    for (final canal in _canais) {
      await _seguro(canal.parar);
      await _seguro(canal.descartar);
    }
  }

  Future<void> _reconciliar({bool imediato = false}) {
    return _fila = _fila.then((_) => _aplicar(imediato: imediato));
  }

  Future<void> _aplicar({required bool imediato}) async {
    if (_descartado) return;
    final alvo = _liberada && estaHabilitada() && _emPrimeiroPlano
        ? _desejada
        : null;
    if (alvo == _tocando) return;

    _cancelarFade();
    final saindo = _ativo;
    final entrando = 1 - _ativo;
    // O canal de entrada pode ainda estar sumindo de uma troca anterior.
    await _seguro(_canais[entrando].parar);
    _volumes[entrando] = 0;

    if (alvo != null) {
      try {
        final inicio = _canais[entrando].tocarEmLoop(alvo.caminhoAsset, 0);
        final limite = limiteInicio;
        await (limite == null ? inicio : inicio.timeout(limite));
      } on Object catch (erro) {
        // Sem plugin ou sem gesto do usuário (web): fica em silêncio e
        // [retomar] tenta outra vez.
        debugPrint('Música: ${alvo.name} não tocou: $erro');
        _tocando = null;
        await _pararTudo();
        return;
      }
      _ativo = entrando;
    }
    _tocando = alvo;

    if (alvo == null && (imediato || _volumes[saindo] == 0)) {
      await _pararTudo();
      return;
    }
    // Não espera a transição: uma troca nova a interrompe onde estiver.
    _cruzar(saindo: saindo, entrando: alvo == null ? null : entrando);
  }

  /// Curva de potência constante: a soma percebida fica estável no meio.
  void _cruzar({required int saindo, required int? entrando}) {
    final inicioSaida = _volumes[saindo];
    final passos = math.max(
      1,
      duracaoTransicao.inMilliseconds ~/ _passo.inMilliseconds,
    );
    var passo = 0;
    _fade = Timer.periodic(_passo, (timer) {
      passo++;
      final t = passo / passos;
      final saida = inicioSaida * math.cos(t * math.pi / 2);
      _volumes[saindo] = saida;
      unawaited(_seguro(() => _canais[saindo].definirVolume(saida)));
      if (entrando != null) {
        final entrada = volumeMaximo * math.sin(t * math.pi / 2);
        _volumes[entrando] = entrada;
        unawaited(_seguro(() => _canais[entrando].definirVolume(entrada)));
      }
      if (passo >= passos) {
        timer.cancel();
        _fade = null;
        _volumes[saindo] = 0;
        unawaited(_seguro(_canais[saindo].parar));
      }
    });
  }

  void _cancelarFade() {
    _fade?.cancel();
    _fade = null;
  }

  Future<void> _pararTudo() async {
    _cancelarFade();
    for (var i = 0; i < _canais.length; i++) {
      _volumes[i] = 0;
      await _seguro(_canais[i].parar);
    }
  }

  static Future<void> _seguro(Future<void> Function() acao) async {
    try {
      await acao();
    } on Object {
      // Falhas de plataforma não podem derrubar o jogo.
    }
  }
}

/// Provider global da música de fundo ligado a [configProvider].
final musicaProvider = Provider<Musica>((ref) {
  final musica = Musica(
    estaHabilitada: () => ref.read(configProvider).musica,
    exigeGesto: kIsWeb,
    limiteInicio: kIsWeb ? const Duration(seconds: 4) : null,
  );
  ref
    ..listen(configProvider.select((c) => c.musica), (_, _) {
      unawaited(musica.retomar());
    })
    ..onDispose(() => unawaited(musica.descartar()));
  return musica;
});
