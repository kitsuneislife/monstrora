import 'dart:async';

import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/ia/config_ia.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';

/// Gerencia a pré-geração em memória de andares e chefe para uma partida.
class Prefetch {
  /// Cria um gerenciador de pré-geração usando [fonte] principal e [local] de fallback.
  Prefetch({
    required this._fonte,
    required this._local,
    this._limiteAndar1 = limiteAndarInicial,
    this._timeout = timeoutIa,
    this._tema = 'Masmorra Viva',
  });

  /// Espera máxima pelo andar inicial antes de cair na fonte local.
  static const Duration limiteAndarInicial = Duration(seconds: 3);

  final FonteConteudo _fonte;
  final FonteConteudo _local;
  final Duration _limiteAndar1;
  final Duration _timeout;
  final String _tema;

  final Map<int, Future<Andar>> _andares = <int, Future<Andar>>{};
  Future<ConteudoChefe>? _chefe;
  final Set<String> _monstrosUsados = <String>{};

  /// Dispara a pré-geração inicial dos andares 1 e 2.
  void iniciar(Mapa mapa) {
    agendarAndar(Regras.andarInicial, mapa);
    agendarAndar(Regras.andarInicial + 1, mapa);
  }

  /// Agenda a geração de [andar] de forma idempotente, sem bloquear o chamador.
  void agendarAndar(int andar, Mapa mapa) {
    if (andar < Regras.andarInicial ||
        andar > Regras.andarPreChefe ||
        _andares.containsKey(andar)) {
      return;
    }

    final contexto = _contextoAndar(andar, mapa);
    final futuro = _fonte.gerarAndar(contexto).then((resultado) {
      _registrarMonstros(resultado);
      return resultado;
    });
    unawaited(futuro.then<void>((_) {}, onError: (Object _, StackTrace _) {}));
    _andares[andar] = futuro;
  }

  /// Obtém o conteúdo de [andar], aguardando até [limite] antes de usar [FonteLocal].
  Future<Andar> obterAndar(int andar, Mapa mapa, {Duration? limite}) async {
    agendarAndar(andar, mapa);
    final futuro = _andares[andar];
    if (futuro == null) {
      final fallback = await _local.gerarAndar(_contextoAndar(andar, mapa));
      _registrarMonstros(fallback);
      return fallback;
    }

    final espera =
        limite ?? (andar == Regras.andarInicial ? _limiteAndar1 : _timeout);
    try {
      return await futuro.timeout(espera);
    } catch (_) {
      final fallback = await _local.gerarAndar(_contextoAndar(andar, mapa));
      _registrarMonstros(fallback);
      _andares[andar] = Future<Andar>.value(fallback);
      return fallback;
    }
  }

  /// Agenda a geração do chefe final de forma idempotente a partir de [resumo].
  void agendarChefe(ResumoPartida resumo) {
    if (_chefe != null) {
      return;
    }
    final futuro = _fonte.gerarChefe(resumo);
    unawaited(futuro.then<void>((_) {}, onError: (Object _, StackTrace _) {}));
    _chefe = futuro;
  }

  /// Obtém o conteúdo do chefe final, aguardando até [limite] antes de usar [FonteLocal].
  Future<ConteudoChefe> obterChefe(
    ResumoPartida resumo, {
    Duration? limite,
  }) async {
    agendarChefe(resumo);
    final espera = limite ?? _timeout;
    try {
      return await _chefe!.timeout(espera);
    } catch (_) {
      final fallback = await _local.gerarChefe(resumo);
      _chefe = Future<ConteudoChefe>.value(fallback);
      return fallback;
    }
  }

  ContextoAndar _contextoAndar(int andar, Mapa mapa) {
    return ContextoAndar(
      andar: andar,
      tema: _tema,
      monstrosUsados: List<String>.unmodifiable(_monstrosUsados),
      tiposDasSalas: <int, TipoSala>{
        for (final sala in mapa.salasDoAndar(andar)) sala.coluna: sala.tipo,
      },
    );
  }

  void _registrarMonstros(Andar andar) {
    for (final sala in andar.salas) {
      final nome = sala.monstro?.nome;
      if (nome != null && nome.isNotEmpty) {
        _monstrosUsados.add(nome);
      }
    }
  }
}
