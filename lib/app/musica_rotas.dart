import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/servicos/musica.dart';
import 'package:material_ui/material_ui.dart';

/// Faixa de cada rota; `null` mantém a que já toca (diálogos, debug).
///
/// [salaAtual] desempata o combate: a sala do chefe tem tema próprio.
Trilha? trilhaDaRota(String? rota, {TipoSala? salaAtual}) {
  return switch (rota) {
    Rotas.inicio || Rotas.taverna || Rotas.codex || Rotas.fim => Trilha.menu,
    Rotas.mapa || Rotas.evento || Rotas.bau => Trilha.exploracao,
    Rotas.fogueira => Trilha.fogueira,
    Rotas.combate =>
      salaAtual == TipoSala.chefe ? Trilha.chefe : Trilha.batalha,
    _ => null,
  };
}

/// Observa a pilha de navegação e pede a faixa da rota que fica no topo.
class ObservadorMusica extends NavigatorObserver {
  /// Cria o observador; [aoMudarTrilha] recebe a faixa da nova rota.
  ObservadorMusica({required this.salaAtual, required this.aoMudarTrilha});

  /// Tipo da sala em que a partida está, para o tema do chefe.
  final TipoSala? Function() salaAtual;

  /// Chamado com a faixa da rota que ficou no topo.
  final void Function(Trilha trilha) aoMudarTrilha;

  void _topo(Route<dynamic>? rota) {
    final trilha = trilhaDaRota(rota?.settings.name, salaAtual: salaAtual());
    if (trilha != null) aoMudarTrilha(trilha);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _topo(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _topo(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute?.isCurrent ?? false) _topo(newRoute);
  }
}
