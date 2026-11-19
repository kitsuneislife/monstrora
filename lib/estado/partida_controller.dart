import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/game/combate.dart' as combate;
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/modelos/partida.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/game/taverna.dart';

/// Conteúdo fixo provisório usado antes da integração com `FonteConteudo` (T3.08).
const ConteudoMonstro monstroFixoConteudo = ConteudoMonstro(
  nome: 'Diabrete das brasas',
  descricao: 'Uma criatura inquieta cercada por fagulhas quentes.',
  personalidade: 'Agressivo e impaciente',
  aparencia: AparenciaMonstro(
    corpo: CorpoMonstro.a,
    cor: CorMonstro.vermelho,
    olhos: OlhosMonstro.angryRed,
    boca: BocaMonstro.closedFangs,
    bracos: BracosMonstro.b,
    pernas: PernasMonstro.a,
    chifres: ChifresMonstro.hornSmall,
  ),
  elemento: Elemento.fogo,
  fraqueza: Elemento.gelo,
  falaEntrada: 'Suas botas vão virar cinza antes do próximo andar.',
  falaDerrota: 'As brasas se apagam com um chiado seco.',
);

/// Orquestra o ciclo de vida da partida atual e o combate ativo via `lib/game/`.
class PartidaController extends Notifier<Partida?> {
  combate.EstadoCombate? _combateAtual;
  List<combate.EventoCombate> _ultimosEventos = const [];
  bool _forcarNotificacao = false;

  @override
  Partida? build() => null;

  @override
  bool updateShouldNotify(Partida? previous, Partida? next) {
    if (_forcarNotificacao) {
      _forcarNotificacao = false;
      return true;
    }
    return super.updateShouldNotify(previous, next);
  }

  /// Combate atualmente em andamento ou recém-finalizado na sala atual.
  combate.EstadoCombate? get combateAtual => _combateAtual;

  /// Eventos produzidos pela última ação de combate, para animação na UI.
  List<combate.EventoCombate> get ultimosEventos => _ultimosEventos;

  /// Inicia uma nova partida determinística a partir de [semente] e da meta atual.
  Partida novaPartida(int semente) {
    final meta = ref.read(metaProvider);
    final rng = Rng(semente);
    final mapa = gerarMapa(rng);
    final heroi = heroiInicial(meta);
    final feiticos = feiticosPorCombate(meta);

    _combateAtual = null;
    _ultimosEventos = const [];

    final partida = Partida(
      semente: semente,
      contadorRng: rng.avancos,
      mapa: mapa,
      heroi: heroi,
      feiticosRestantes: feiticos,
    );
    _atualizarEstado(partida, forcarNotificacao: true);
    return partida;
  }

  /// Entra em [sala] após validar que está alcançável a partir da posição atual.
  void entrarSala(Sala sala) {
    final partida = state;
    if (partida == null || partida.terminada) {
      throw StateError('Não há partida ativa para entrar em uma sala.');
    }

    final alcancaveis = salasAlcancaveis(partida.mapa, partida.salaAtual);
    Sala? destino;
    for (final candidata in alcancaveis) {
      if (candidata.andar == sala.andar && candidata.coluna == sala.coluna) {
        destino = candidata;
        break;
      }
    }
    if (destino == null) {
      throw StateError(
        'Sala (${sala.andar}, ${sala.coluna}) não é alcançável a partir da posição atual.',
      );
    }

    final meta = ref.read(metaProvider);
    final feiticos = feiticosPorCombate(meta);
    var heroiAtualizado = partida.heroi;

    _combateAtual = null;
    _ultimosEventos = const [];

    switch (destino.tipo) {
      case TipoSala.combate:
        final conteudo = destino.monstro ?? monstroFixoConteudo;
        final monstro = combate.criarMonstro(conteudo, destino.andar);
        _combateAtual = combate.iniciarCombate(
          heroi: heroiAtualizado,
          monstro: monstro,
          andar: destino.andar,
          feiticosRestantes: feiticos,
        );
      case TipoSala.chefe:
        final conteudoChefe =
            partida.chefe ??
            ConteudoChefe(
              monstro: destino.monstro ?? monstroFixoConteudo,
              falasFases: const [],
            );
        final chefe = combate.criarChefe(conteudoChefe, destino.andar);
        _combateAtual = combate.iniciarCombate(
          heroi: heroiAtualizado,
          monstro: chefe,
          andar: destino.andar,
          feiticosRestantes: feiticos,
        );
      case TipoSala.fogueira:
        final cura = (heroiAtualizado.pvMax * Regras.curaFogueiraFracao)
            .round();
        final novoPv = min(heroiAtualizado.pvMax, heroiAtualizado.pv + cura);
        heroiAtualizado = heroiAtualizado.copyWith(pv: novoPv);
      case TipoSala.evento:
      case TipoSala.bau:
        break;
    }

    final atualizada = partida.copyWith(
      salaAtualAndar: destino.andar,
      salaAtualColuna: destino.coluna,
      heroi: heroiAtualizado,
      feiticosRestantes: feiticos,
    );
    _atualizarEstado(atualizada, forcarNotificacao: true);
  }

  /// Atalho para iniciar um combate isolado com monstro fixo (tela de debug v0).
  void iniciarCombateFixo({int semente = 42, int andar = 5, int pocoes = 1}) {
    final meta = ref.read(metaProvider);
    final rng = Rng(semente);
    final mapa = gerarMapa(rng);
    final heroiBase = heroiInicial(meta);
    final heroi = heroiBase.copyWith(pocoes: max(heroiBase.pocoes, pocoes));
    final feiticos = feiticosPorCombate(meta);
    final monstro = combate.criarMonstro(monstroFixoConteudo, andar);

    _combateAtual = combate.iniciarCombate(
      heroi: heroi,
      monstro: monstro,
      andar: andar,
      feiticosRestantes: feiticos,
    );
    _ultimosEventos = const [];

    final partida = Partida(
      semente: semente,
      contadorRng: rng.avancos,
      mapa: mapa,
      heroi: heroi,
      feiticosRestantes: feiticos,
    );
    _atualizarEstado(partida, forcarNotificacao: true);
  }

  /// Executa um ataque básico no combate ativo e devolve os eventos gerados.
  List<combate.EventoCombate> atacar() => _executarAcaoCombate(combate.atacar);

  /// Executa a postura defensiva no combate ativo e devolve os eventos gerados.
  List<combate.EventoCombate> defender() =>
      _executarAcaoCombate(combate.executarDefender);

  /// Usa uma poção no combate ativo e devolve os eventos gerados.
  List<combate.EventoCombate> usarPocao() =>
      _executarAcaoCombate(combate.executarUsarPocao);

  /// Marca a sala atual como resolvida e limpa o combate encerrado, se houver.
  void resolverSala() {
    final partida = state;
    if (partida == null) {
      return;
    }

    final salaAtual = partida.salaAtual;
    var mapaAtualizado = partida.mapa;
    if (salaAtual != null) {
      final salasAtualizadas = List<Sala>.unmodifiable([
        for (final sala in partida.mapa.salas)
          if (sala.andar == salaAtual.andar && sala.coluna == salaAtual.coluna)
            sala.copyWith(resolvida: true)
          else
            sala,
      ]);
      mapaAtualizado = partida.mapa.copyWith(salas: salasAtualizadas);
    }

    if (_combateAtual != null &&
        _combateAtual!.resultado != combate.ResultadoCombate.emAndamento) {
      _combateAtual = null;
    }

    _atualizarEstado(
      partida.copyWith(mapa: mapaAtualizado),
      forcarNotificacao: true,
    );
  }

  /// Encerra a partida atual de forma idempotente e registra o resumo na meta.
  void terminar({bool? vitoria}) {
    final partida = state;
    if (partida == null || partida.terminada) {
      return;
    }

    final combateAtualLocal = _combateAtual;
    final venceu =
        vitoria ??
        (combateAtualLocal != null &&
            combateAtualLocal.monstro.ehChefe &&
            combateAtualLocal.resultado == combate.ResultadoCombate.vitoria);
    final andarAlcancado =
        partida.salaAtualAndar ?? combateAtualLocal?.andar ?? 0;

    ref
        .read(metaProvider.notifier)
        .registrarFimPartida(
          ResumoFim(andarAlcancado: andarAlcancado, vitoria: venceu),
        );

    _atualizarEstado(
      partida.copyWith(terminada: true),
      forcarNotificacao: true,
    );
  }

  List<combate.EventoCombate> _executarAcaoCombate(
    combate.ResultadoAcao Function(combate.EstadoCombate estado, Rng rng) acao,
  ) {
    final partida = state;
    final atual = _combateAtual;
    if (partida == null ||
        partida.terminada ||
        atual == null ||
        atual.resultado != combate.ResultadoCombate.emAndamento) {
      return const [];
    }

    final rng = Rng(partida.semente, avancos: partida.contadorRng);
    final resultado = acao(atual, rng);

    _combateAtual = resultado.estado;
    _ultimosEventos = List<combate.EventoCombate>.unmodifiable(
      resultado.eventos,
    );

    var atualizada = partida.copyWith(
      contadorRng: rng.avancos,
      heroi: resultado.estado.heroi,
      feiticosRestantes: resultado.estado.feiticosRestantes,
    );

    if (resultado.estado.resultado == combate.ResultadoCombate.vitoria) {
      final ouro = resultado.estado.monstro.ehChefe
          ? Regras.ouroChefe
          : Regras.ouroMonstro(resultado.estado.andar);
      ref.read(metaProvider.notifier).adicionarOuro(ouro);
      atualizada = atualizada.copyWith(
        ouroGanho: atualizada.ouroGanho + ouro,
        monstrosDerrotados: List<String>.unmodifiable([
          ...atualizada.monstrosDerrotados,
          resultado.estado.monstro.conteudo.nome,
        ]),
      );
      _atualizarEstado(atualizada, forcarNotificacao: true);
    } else if (resultado.estado.resultado == combate.ResultadoCombate.derrota) {
      _atualizarEstado(atualizada, forcarNotificacao: true);
      terminar(vitoria: false);
    } else {
      _atualizarEstado(atualizada, forcarNotificacao: true);
    }

    return _ultimosEventos;
  }

  void _atualizarEstado(Partida? novoEstado, {bool forcarNotificacao = false}) {
    _forcarNotificacao = forcarNotificacao;
    try {
      state = novoEstado;
    } finally {
      _forcarNotificacao = false;
    }
  }
}

/// Provider global da partida atual (`null` quando o jogador está fora de partida).
final partidaProvider = NotifierProvider<PartidaController, Partida?>(
  PartidaController.new,
);
