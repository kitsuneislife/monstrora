import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/dados/save.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/combate.dart' as combate;
import 'package:masmorra_viva/game/entrada_feitico.dart';
import 'package:masmorra_viva/game/evento.dart' as evento_regras;
import 'package:masmorra_viva/game/feitico.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/inventario.dart' as inventario;
import 'package:masmorra_viva/game/loot.dart' as loot;
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/modelos/partida.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/resumo.dart' as resumo_fim;
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/game/taverna.dart';
import 'package:masmorra_viva/ia/config_ia.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';
import 'package:masmorra_viva/ia/prefetch.dart';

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

/// Resumo do ganho de XP da criatura ativa ao vencer um combate.
class GanhoXp {
  /// Cria um registro de progressão de XP, nível e evolução.
  const GanhoXp({
    required this.nivelAntes,
    required this.xpAntes,
    required this.xpMaxAntes,
    required this.nivelDepois,
    required this.xpDepois,
    required this.xpMaxDepois,
    required this.evoluiu,
  });

  /// Nível da criatura ativa antes do ganho de XP.
  final int nivelAntes;

  /// XP acumulado no nível anterior.
  final int xpAntes;

  /// XP necessário para sair do nível anterior.
  final int xpMaxAntes;

  /// Nível da criatura ativa após o ganho de XP.
  final int nivelDepois;

  /// XP acumulado no nível atual.
  final int xpDepois;

  /// XP necessário para sair do nível atual.
  final int xpMaxDepois;

  /// Verdadeiro quando a criatura atingiu a evolução neste ganho.
  final bool evoluiu;

  /// Verdadeiro quando a criatura subiu pelo menos um nível.
  bool get subiuDeNivel => nivelDepois > nivelAntes;
}

/// Orquestra o ciclo de vida da partida atual e o combate ativo via `lib/game/`.
class PartidaController extends Notifier<Partida?> {
  combate.EstadoCombate? _combateAtual;
  List<combate.EventoCombate> _ultimosEventos = const [];
  bool _forcarNotificacao = false;
  Prefetch? _prefetch;
  bool _carregandoSala = false;
  bool _descartado = false;
  bool _julgando = false;
  bool _resolvendo = false;
  int _ultimoOuroCombate = 0;
  int _ultimoMarcoColecaoOuro = 0;
  ItemSorteado? _ultimoLootCombate;
  GanhoXp? _ultimoGanhoXp;
  ResultadoFeitico? _ultimoResultadoFeitico;
  final List<resumo_fim.FeiticoRegistrado> _feiticosLancados = [];
  resumo_fim.ResumoFim? _ultimoResumoFim;

  @override
  Partida? build() {
    _descartado = false;
    ref.onDispose(() => _descartado = true);
    return null;
  }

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

  /// Indica se a entrada na sala atual está aguardando conteúdo pré-gerado.
  bool get carregandoSala => _carregandoSala;

  /// Indica se há um Feitiço Livre aguardando julgamento da fonte de conteúdo.
  bool get julgando => _julgando;

  /// Indica se a tela ou controller está resolvendo uma transição de combate.
  bool get resolvendo => _resolvendo || _carregandoSala;

  /// Ouro base ganho pela vitória no combate recém-encerrado.
  int get ultimoOuroCombate => _ultimoOuroCombate;

  /// Ouro extra ganho por marco de coleção no combate recém-encerrado.
  int get ultimoMarcoColecaoOuro => _ultimoMarcoColecaoOuro;

  /// Loot sorteado na vitória do combate recém-encerrado, se houver.
  ItemSorteado? get ultimoLootCombate => _ultimoLootCombate;

  /// Progresso de XP e evolução da criatura ativa no último combate vencido.
  GanhoXp? get ultimoGanhoXp => _ultimoGanhoXp;

  /// Resultado do último Feitiço Livre conjurado, quando disponível.
  ResultadoFeitico? get ultimoResultadoFeitico => _ultimoResultadoFeitico;

  /// Feitiços livres lançados nesta partida com suas notas de criatividade.
  List<resumo_fim.FeiticoRegistrado> get feiticosLancados =>
      List<resumo_fim.FeiticoRegistrado>.unmodifiable(_feiticosLancados);

  /// Resumo consolidado do encerramento da última partida, quando finalizada.
  resumo_fim.ResumoFim? get ultimoResumoFim => _ultimoResumoFim;

  /// Define o estado de resolução de transição/animação no combate ativo.
  void definirResolvendo(bool valor) {
    if (_resolvendo == valor) {
      return;
    }
    _resolvendo = valor;
    if (state != null) {
      _atualizarEstado(state, forcarNotificacao: true);
    }
  }

  /// Total de Feitiços Livres permitidos por combate segundo a meta atual.
  int get totalFeiticosCombate => feiticosPorCombate(ref.read(metaProvider));

  /// Inicia uma nova partida determinística a partir de [semente], [inicial] e da meta atual.
  Partida novaPartida(int semente, {Elemento inicial = Elemento.fogo}) {
    ref.read(metaProvider.notifier).registrarDomada(inicialDe(inicial).nome);
    final meta = ref.read(metaProvider);
    final rng = Rng(semente);
    final mapa = gerarMapa(rng);
    final heroi = heroiInicial(meta, inicial: inicial);
    final feiticos = feiticosPorCombate(meta);

    _combateAtual = null;
    _ultimosEventos = const [];
    _carregandoSala = false;
    _resolvendo = false;
    _ultimoOuroCombate = 0;
    _ultimoMarcoColecaoOuro = 0;
    _ultimoLootCombate = null;
    _ultimoGanhoXp = null;
    _feiticosLancados.clear();
    _ultimoResumoFim = null;
    apagarPartidaSalva();
    _prefetch = Prefetch(
      fonte: ref.read(fonteConteudoProvider),
      local: ref.read(fonteLocalProvider),
    )..iniciar(mapa);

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

  /// Aguarda até [limite] pelo conteúdo do andar inicial e o materializa no mapa.
  Future<Partida> prepararAndarInicial({
    Duration limite = Prefetch.limiteAndarInicial,
  }) async {
    final partida = state;
    if (partida == null) {
      throw StateError('Não há partida ativa para preparar o andar inicial.');
    }

    final prefetch = _garantirPrefetch();
    final conteudoAndar = await prefetch.obterAndar(
      Regras.andarInicial,
      partida.mapa,
      limite: limite,
    );

    final base = _descartado ? partida : (state ?? partida);
    final mapaAtualizado = _materializarAndar(
      base.mapa,
      Regras.andarInicial,
      conteudoAndar,
    );
    final atualizada = base.copyWith(mapa: mapaAtualizado);
    if (!_descartado) {
      _atualizarEstado(atualizada, forcarNotificacao: true);
    }
    return atualizada;
  }

  /// Entra em [sala] após validar que está alcançável a partir da posição atual.
  void entrarSala(Sala sala) {
    final partida = state;
    if (partida == null || partida.terminada) {
      throw StateError('Não há partida ativa para entrar em uma sala.');
    }

    final destino = _validarDestino(partida, sala);
    _aplicarEntradaSala(partida, destino);
  }

  /// Entra em [sala] materializando o conteúdo pré-gerado e agendando o próximo andar.
  Future<void> entrarSalaComConteudo(Sala sala) async {
    final partidaInicial = state;
    if (partidaInicial == null || partidaInicial.terminada) {
      throw StateError('Não há partida ativa para entrar em uma sala.');
    }

    var destino = _validarDestino(partidaInicial, sala);
    final prefetch = _garantirPrefetch();

    if (destino.andar + 1 <= Regras.andarPreChefe) {
      prefetch.agendarAndar(destino.andar + 1, partidaInicial.mapa);
    }
    if (destino.andar == 6 ||
        (destino.tipo == TipoSala.chefe && partidaInicial.chefe == null)) {
      prefetch.agendarChefe(_montarResumo(partidaInicial));
    }

    final precisaAndar =
        (destino.tipo.temMonstro && destino.monstro == null) ||
        (destino.tipo == TipoSala.evento && destino.evento == null);
    final precisaChefe =
        destino.tipo == TipoSala.chefe && partidaInicial.chefe == null;

    var partidaAtual = partidaInicial;
    if (precisaAndar || precisaChefe) {
      _carregandoSala = true;
      _atualizarEstado(partidaAtual, forcarNotificacao: true);
      try {
        if (precisaAndar) {
          final conteudoAndar = await prefetch.obterAndar(
            destino.andar,
            partidaAtual.mapa,
          );
          if (_descartado) {
            return;
          }
          final mapaAtualizado = _materializarAndar(
            partidaAtual.mapa,
            destino.andar,
            conteudoAndar,
          );
          partidaAtual = partidaAtual.copyWith(mapa: mapaAtualizado);
          destino =
              mapaAtualizado.salaEm(destino.andar, destino.coluna) ?? destino;
        } else if (precisaChefe) {
          final conteudoChefe = await prefetch.obterChefe(
            _montarResumo(partidaAtual),
          );
          if (_descartado) {
            return;
          }
          partidaAtual = partidaAtual.copyWith(chefe: conteudoChefe);
        }
      } finally {
        _carregandoSala = false;
      }
    }

    if (_descartado) {
      return;
    }
    _aplicarEntradaSala(partidaAtual, destino);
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
      rng: rng,
    );
    _ultimosEventos = const [];
    _prefetch = null;
    _carregandoSala = false;
    _resolvendo = false;
    _ultimoOuroCombate = 0;
    _ultimoMarcoColecaoOuro = 0;
    _ultimoLootCombate = null;
    _ultimoGanhoXp = null;
    _feiticosLancados.clear();
    _ultimoResumoFim = null;

    final partida = Partida(
      semente: semente,
      contadorRng: rng.avancos,
      mapa: mapa,
      heroi: heroi,
      feiticosRestantes: feiticos,
    );
    _atualizarEstado(partida, forcarNotificacao: true);
  }

  /// Executa o golpe [indice] da criatura ativa e devolve os eventos gerados.
  List<combate.EventoCombate> golpear(int indice) => _executarAcaoCombate(
    (estado, rng) => combate.golpear(estado, indice, rng),
  );

  /// Troca a criatura ativa para [indice] gastando o turno e devolve os eventos gerados.
  List<combate.EventoCombate> trocar(int indice) => _executarAcaoCombate(
    (estado, rng) => combate.trocar(estado, indice, rng),
  );

  /// Atalho para executar o golpe neutro (índice 0) da criatura ativa.
  List<combate.EventoCombate> atacar() => golpear(0);

  /// Executa a postura defensiva no combate ativo e devolve os eventos gerados.
  List<combate.EventoCombate> defender() =>
      _executarAcaoCombate(combate.executarDefender);

  /// Usa uma poção no combate ativo e devolve os eventos gerados.
  List<combate.EventoCombate> usarPocao() =>
      _executarAcaoCombate(combate.executarUsarPocao);

  /// Tenta domar o monstro ativo gastando 1 isca e devolve os eventos gerados.
  List<combate.EventoCombate> domar() => _executarAcaoCombate(combate.domar);

  /// Chance atual de domar o monstro, ou `null` se não for possível domar agora.
  double? get chanceDomarAtual {
    final partida = state;
    final atual = _combateAtual;
    if (partida == null ||
        partida.terminada ||
        atual == null ||
        atual.resultado != combate.ResultadoCombate.emAndamento ||
        atual.monstro.ehChefe ||
        atual.heroi.iscas <= 0) {
      return null;
    }
    return combate.chanceDomar(atual.monstro, bonus: atual.heroi.bonusDomar);
  }

  /// Criatura recém-domada aguardando decisão quando a equipe já estava cheia.
  Criatura? get domadaPendente => _combateAtual?.domadaPendente;

  /// Substitui a criatura de [indice] pela [domadaPendente] e limpa a pendência.
  void soltarParaDomar(int indice) {
    final partida = state;
    final atual = _combateAtual;
    final pendente = atual?.domadaPendente;
    if (partida == null || atual == null || pendente == null) {
      return;
    }
    RangeError.checkValidIndex(indice, atual.heroi.equipe, 'indice');
    final novaEquipe = List<Criatura>.unmodifiable([
      for (var i = 0; i < atual.heroi.equipe.length; i++)
        i == indice ? pendente : atual.heroi.equipe[i],
    ]);
    final novoHeroi = atual.heroi.copyWith(equipe: novaEquipe);
    _combateAtual = atual.copyWith(heroi: novoHeroi, domadaPendente: null);
    final marcos = ref
        .read(metaProvider.notifier)
        .registrarDomada(pendente.conteudo.nome);
    for (final marco in marcos) {
      _ultimoMarcoColecaoOuro += marco.ouro;
    }
    _atualizarEstado(
      partida.copyWith(heroi: novoHeroi),
      forcarNotificacao: true,
    );
  }

  /// Descarta a [domadaPendente] mantendo a equipe atual intacta.
  void desistirDomada() {
    final partida = state;
    final atual = _combateAtual;
    if (partida == null || atual == null || atual.domadaPendente == null) {
      return;
    }
    _combateAtual = atual.copyWith(domadaPendente: null);
    _atualizarEstado(partida, forcarNotificacao: true);
  }

  /// Conjura um Feitiço Livre com [textoBruto], respeitando a espera mínima de 1,2 s.
  Future<ResultadoFeitico?> lancarFeitico(String textoBruto) async {
    final partida = state;
    final atual = _combateAtual;
    if (partida == null ||
        partida.terminada ||
        atual == null ||
        atual.resultado != combate.ResultadoCombate.emAndamento ||
        atual.feiticosRestantes <= 0 ||
        _julgando ||
        _resolvendo) {
      return null;
    }

    final textoLimpo = higienizar(textoBruto);
    if (textoLimpo == null) {
      return null;
    }

    _julgando = true;
    _ultimoResultadoFeitico = null;
    _atualizarEstado(partida, forcarNotificacao: true);

    final contexto = ContextoFeitico(
      texto: textoLimpo,
      monstro: atual.monstro.conteudo,
      pvHeroi: atual.heroi.pv,
      pvMonstro: atual.monstro.pv,
      andar: atual.andar,
    );

    final fonte = ref.read(fonteConteudoProvider);
    final local = ref.read(fonteLocalProvider);
    final Veredito veredito;
    try {
      final resultados = await Future.wait<Object?>([
        Future<Veredito>.sync(() => fonte.julgarFeitico(contexto))
            .catchError((_) => local.julgarFeitico(contexto)),
        Future<void>.delayed(Tempos.dadoMinimo),
      ]);
      veredito = resultados.first! as Veredito;
    } finally {
      _julgando = false;
    }

    if (_descartado) {
      return null;
    }
    final partidaAtual = state;
    final combateEmCurso = _combateAtual;
    if (partidaAtual == null ||
        partidaAtual.terminada ||
        !identical(combateEmCurso, atual) ||
        combateEmCurso!.resultado != combate.ResultadoCombate.emAndamento) {
      if (partidaAtual != null) {
        _atualizarEstado(partidaAtual, forcarNotificacao: true);
      }
      return null;
    }

    final rng = Rng(partidaAtual.semente, avancos: partidaAtual.contadorRng);
    final resultado = aplicarFeitico(
      combateEmCurso,
      veredito,
      combateEmCurso.andar,
      rng: rng,
    );

    _combateAtual = resultado.estado;
    _ultimoResultadoFeitico = resultado;
    _ultimosEventos = List<combate.EventoCombate>.unmodifiable(
      resultado.eventos,
    );
    _feiticosLancados.add(
      resumo_fim.FeiticoRegistrado(
        texto: textoLimpo,
        criatividade: veredito.criatividade,
      ),
    );

    if (resultado.ouroBonus > 0) {
      ref.read(metaProvider.notifier).adicionarOuro(resultado.ouroBonus);
    }

    final marcantesAtualizados =
        veredito.criatividade >= Regras.criatividadeMinOuro
        ? List<String>.unmodifiable([
            ...partidaAtual.feiticosMarcantes,
            textoLimpo,
          ])
        : partidaAtual.feiticosMarcantes;

    var atualizada = partidaAtual.copyWith(
      contadorRng: rng.avancos,
      heroi: resultado.estado.heroi,
      feiticosRestantes: resultado.estado.feiticosRestantes,
      ouroGanho: partidaAtual.ouroGanho + resultado.ouroBonus,
      feiticosMarcantes: marcantesAtualizados,
    );

    if (resultado.estado.resultado == combate.ResultadoCombate.vitoria) {
      _finalizarVitoriaCombate(atualizada, resultado.estado, rng);
    } else if (resultado.estado.resultado == combate.ResultadoCombate.derrota) {
      _atualizarEstado(atualizada, forcarNotificacao: true);
      terminar(vitoria: false);
    } else {
      _atualizarEstado(atualizada, forcarNotificacao: true);
    }

    return resultado;
  }

  /// Limpa o resultado em cache do último Feitiço Livre após fechar a folha.
  void limparResultadoFeitico() {
    _ultimoResultadoFeitico = null;
  }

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

    _resolvendo = false;
    _ultimoOuroCombate = 0;
    _ultimoMarcoColecaoOuro = 0;
    _ultimoLootCombate = null;
    _ultimoGanhoXp = null;
    if (_combateAtual != null &&
        _combateAtual!.resultado != combate.ResultadoCombate.emAndamento) {
      _combateAtual = null;
    }

    final atualizada = partida.copyWith(mapa: mapaAtualizado);
    _atualizarEstado(atualizada, forcarNotificacao: true);
    _salvarPartidaAtual(atualizada);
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
    final metaAntes = ref.read(metaProvider);
    final resumo = resumo_fim.montarResumoFim(
      partida: partida,
      vitoria: venceu,
      metaAnterior: metaAntes,
      feiticos: _feiticosLancados,
      andarFallback: combateAtualLocal?.andar,
    );
    _ultimoResumoFim = resumo;

    ref.read(metaProvider.notifier).registrarFimPartida(resumo.paraMeta());

    _atualizarEstado(
      partida.copyWith(terminada: true),
      forcarNotificacao: true,
    );
    apagarPartidaSalva();
  }

  /// Aplica a opção [indice] do evento ativo da sala atual e devolve o resultado.
  evento_regras.ResultadoEvento escolherOpcao(int indice) {
    final partida = state;
    if (partida == null || partida.terminada) {
      throw StateError('Não há partida ativa para resolver um evento.');
    }
    final evento = partida.salaAtual?.evento;
    if (evento == null) {
      throw StateError('A sala atual não possui um evento ativo.');
    }
    RangeError.checkValidIndex(indice, evento.opcoes, 'indice');

    final opcao = evento.opcoes[indice];
    final rng = Rng(partida.semente, avancos: partida.contadorRng);
    final resultado = evento_regras.aplicarOpcao(partida, opcao, rng);

    if (resultado.deltaOuro > 0) {
      ref.read(metaProvider.notifier).adicionarOuro(resultado.deltaOuro);
    }

    _atualizarEstado(resultado.partida, forcarNotificacao: true);

    if (resultado.partida.heroi.pv <= 0) {
      terminar(vitoria: false);
    }

    return resultado;
  }

  /// Equipa [item] no herói fora de combate e atualiza os atributos da partida.
  inventario.ResultadoInventario equipar(Item item) {
    final partida = state;
    if (partida == null || partida.terminada) {
      throw StateError('Não há partida ativa para equipar um item.');
    }
    if (_combateAtual != null &&
        _combateAtual!.resultado == combate.ResultadoCombate.emAndamento) {
      throw StateError('Não é possível equipar itens durante um combate.');
    }

    final resultado = inventario.equiparItem(partida.heroi, item);
    final atualizada = partida.copyWith(heroi: resultado.heroi);
    _atualizarEstado(atualizada, forcarNotificacao: true);
    if (atualizada.salaAtual == null || atualizada.salaAtual!.resolvida) {
      _salvarPartidaAtual(atualizada);
    }
    if (item.raridade == Raridade.lendario) {
      ref.read(metaProvider.notifier).registrarItemLendario(item);
    }
    return resultado;
  }

  /// Guarda [item] na mochila do herói durante a partida.
  inventario.ResultadoInventario guardar(Item item) {
    final partida = state;
    if (partida == null || partida.terminada) {
      throw StateError('Não há partida ativa para guardar um item.');
    }

    final resultado = inventario.guardarItem(partida.heroi, item);
    final atualizada = partida.copyWith(heroi: resultado.heroi);
    _atualizarEstado(atualizada, forcarNotificacao: true);
    if (atualizada.salaAtual == null || atualizada.salaAtual!.resolvida) {
      _salvarPartidaAtual(atualizada);
    }
    if (item.raridade == Raridade.lendario) {
      ref.read(metaProvider.notifier).registrarItemLendario(item);
    }
    return resultado;
  }

  (List<Sala>, int?, int?)? _ultimaFogueiraDescansada;

  /// Cura o herói na fogueira atual em até `Regras.curaFogueiraFracao` do máximo.
  int descansar() {
    final partida = state;
    if (partida == null || partida.terminada) {
      throw StateError('Não há partida ativa para descansar.');
    }
    final salaAtual = partida.salaAtual;
    if (salaAtual?.resolvida == true) {
      return 0;
    }
    if (salaAtual != null &&
        _ultimaFogueiraDescansada != null &&
        identical(_ultimaFogueiraDescansada!.$1, partida.mapa.salas) &&
        _ultimaFogueiraDescansada!.$2 == partida.salaAtualAndar &&
        _ultimaFogueiraDescansada!.$3 == partida.salaAtualColuna) {
      return 0;
    }
    if (salaAtual != null) {
      _ultimaFogueiraDescansada = (
        partida.mapa.salas,
        partida.salaAtualAndar,
        partida.salaAtualColuna,
      );
    }

    final heroi = partida.heroi;
    var totalCurado = 0;
    final novaEquipe = List<Criatura>.unmodifiable([
      for (final criatura in heroi.equipe)
        () {
          final pvMax = heroi.pvMaxDe(criatura);
          final cura =
              (pvMax * (Regras.curaFogueiraFracao + heroi.bonusCuraFogueira))
                  .round();
          final novoPv = min(pvMax, criatura.pv + cura);
          totalCurado += novoPv - criatura.pv;
          return criatura.copyWith(pv: novoPv);
        }(),
    ]);

    if (totalCurado > 0) {
      _atualizarEstado(
        partida.copyWith(heroi: heroi.copyWith(equipe: novaEquipe)),
        forcarNotificacao: true,
      );
    }
    return totalCurado;
  }

  int _contadorItensGerados = 0;

  /// Sorteia (se necessário) e batiza um item de baú ou loot com timeout e fallback local.
  Future<Item> abrirBau({ItemSorteado? itemSorteado}) async {
    final partidaInicial = state;
    if (partidaInicial == null || partidaInicial.terminada) {
      throw StateError('Não há partida ativa para abrir um baú.');
    }

    var partidaAtual = partidaInicial;
    final ItemSorteado sorteado;
    if (itemSorteado != null) {
      sorteado = itemSorteado;
    } else {
      final rng = Rng(partidaAtual.semente, avancos: partidaAtual.contadorRng);
      sorteado = loot.sortearItem(
        rng,
        deBau: true,
        sorte: partidaAtual.heroi.temEfeito(EfeitoItem.sorte),
      );
      final ganhouIsca = rng.chance(Regras.chanceIscaBau);
      partidaAtual = partidaAtual.copyWith(
        contadorRng: rng.avancos,
        heroi: ganhouIsca
            ? partidaAtual.heroi.copyWith(iscas: partidaAtual.heroi.iscas + 1)
            : partidaAtual.heroi,
      );
      _atualizarEstado(partidaAtual);
    }

    NomeItem batismo;
    try {
      batismo = await ref
          .read(fonteConteudoProvider)
          .batizarItem(sorteado)
          .timeout(timeoutIa);
    } catch (_) {
      batismo = await ref.read(fonteLocalProvider).batizarItem(sorteado);
    }

    final permiteEfeito =
        sorteado.raridade == Raridade.epico ||
        sorteado.raridade == Raridade.lendario;
    final efeitoEspecial = permiteEfeito
        ? (batismo.efeitoEspecial != EfeitoItem.nenhum
              ? batismo.efeitoEspecial
              : sorteado.efeitoEspecial)
        : EfeitoItem.nenhum;

    final item = Item(
      id: 'item-${partidaAtual.semente}-${++_contadorItensGerados}-${sorteado.slot.name}',
      slot: sorteado.slot,
      raridade: sorteado.raridade,
      bonus: sorteado.bonus,
      efeitoEspecial: efeitoEspecial,
      nome: batismo.nome,
      descricao: batismo.descricao,
      icone: batismo.icone,
    );

    if (!_descartado && item.raridade == Raridade.lendario) {
      ref.read(metaProvider.notifier).registrarItemLendario(item);
    }

    return item;
  }

  List<combate.EventoCombate> _executarAcaoCombate(
    combate.ResultadoAcao Function(combate.EstadoCombate estado, Rng rng) acao,
  ) {
    final partida = state;
    final atual = _combateAtual;
    if (partida == null ||
        partida.terminada ||
        atual == null ||
        atual.resultado != combate.ResultadoCombate.emAndamento ||
        _julgando ||
        _resolvendo) {
      return const [];
    }

    final rng = Rng(partida.semente, avancos: partida.contadorRng);
    final resultado = acao(atual, rng);

    _combateAtual = resultado.estado;
    _ultimosEventos = List<combate.EventoCombate>.unmodifiable(
      resultado.eventos,
    );

    final atualizada = partida.copyWith(
      contadorRng: rng.avancos,
      heroi: resultado.estado.heroi,
      feiticosRestantes: resultado.estado.feiticosRestantes,
    );

    if (resultado.estado.resultado == combate.ResultadoCombate.vitoria) {
      _finalizarVitoriaCombate(atualizada, resultado.estado, rng);
    } else if (resultado.estado.resultado == combate.ResultadoCombate.derrota) {
      _atualizarEstado(atualizada, forcarNotificacao: true);
      terminar(vitoria: false);
    } else {
      _atualizarEstado(atualizada, forcarNotificacao: true);
    }

    return _ultimosEventos;
  }

  void _finalizarVitoriaCombate(
    Partida atualizada,
    combate.EstadoCombate estadoVitoria,
    Rng rng,
  ) {
    final ehElite = estadoVitoria.monstro.elite;
    final ouroBase = estadoVitoria.monstro.ehChefe
        ? Regras.ouroChefe
        : Regras.ouroMonstro(estadoVitoria.andar);
    final ouro = ehElite ? ouroBase * Regras.multOuroElite : ouroBase;
    ref.read(metaProvider.notifier).adicionarOuro(ouro);
    _ultimoOuroCombate = ouro;

    final foiDomado = estadoVitoria.log.any(
      (e) => e.tipo == combate.TipoEventoCombate.domado,
    );
    if (foiDomado && estadoVitoria.domadaPendente == null) {
      final marcos = ref
          .read(metaProvider.notifier)
          .registrarDomada(estadoVitoria.monstro.conteudo.nome);
      for (final marco in marcos) {
        _ultimoMarcoColecaoOuro += marco.ouro;
      }
    }
    if (!estadoVitoria.monstro.ehChefe && !foiDomado) {
      final temSorte = estadoVitoria.heroi.temEfeito(EfeitoItem.sorte);
      _ultimoLootCombate = loot.caiItem(rng, sorte: temSorte)
          ? loot.sortearItem(rng, deBau: false, sorte: temSorte)
          : null;
    } else {
      _ultimoLootCombate = null;
    }

    final ativaAntes = atualizada.heroi.criaturaAtiva;
    var heroiComXp = atualizada.heroi.aplicarXpVitoria(
      estadoVitoria.andar,
      multiplicador: ehElite ? Regras.multXpElite : 1.0,
    );
    if (ehElite) {
      heroiComXp = heroiComXp.copyWith(
        iscas: heroiComXp.iscas + Regras.iscasBonusElite,
      );
    }
    final ativaDepois = heroiComXp.criaturaAtiva;
    _ultimoGanhoXp = ativaAntes.viva
        ? GanhoXp(
            nivelAntes: ativaAntes.nivel,
            xpAntes: ativaAntes.xp,
            xpMaxAntes: Regras.xpParaNivel(ativaAntes.nivel),
            nivelDepois: ativaDepois.nivel,
            xpDepois: ativaDepois.xp,
            xpMaxDepois: Regras.xpParaNivel(ativaDepois.nivel),
            evoluiu: !ativaAntes.evoluida && ativaDepois.evoluida,
          )
        : null;
    _combateAtual = estadoVitoria.copyWith(heroi: heroiComXp);

    final finalizada = atualizada.copyWith(
      contadorRng: rng.avancos,
      heroi: heroiComXp,
      ouroGanho: atualizada.ouroGanho + ouro,
      monstrosDerrotados: List<String>.unmodifiable([
        ...atualizada.monstrosDerrotados,
        estadoVitoria.monstro.conteudo.nome,
      ]),
    );
    _atualizarEstado(finalizada, forcarNotificacao: true);
  }

  Prefetch _garantirPrefetch() {
    return _prefetch ??= Prefetch(
      fonte: ref.read(fonteConteudoProvider),
      local: ref.read(fonteLocalProvider),
    );
  }

  Sala _validarDestino(Partida partida, Sala sala) {
    final alcancaveis = salasAlcancaveis(partida.mapa, partida.salaAtual);
    for (final candidata in alcancaveis) {
      if (candidata.andar == sala.andar && candidata.coluna == sala.coluna) {
        return candidata;
      }
    }
    throw StateError(
      'Sala (${sala.andar}, ${sala.coluna}) não é alcançável a partir da posição atual.',
    );
  }

  void _aplicarEntradaSala(Partida partida, Sala destino) {
    final meta = ref.read(metaProvider);
    final feiticos = feiticosPorCombate(meta);
    var heroiAtualizado = partida.heroi;

    _combateAtual = null;
    _ultimosEventos = const [];
    _resolvendo = false;
    _ultimoOuroCombate = 0;
    _ultimoMarcoColecaoOuro = 0;
    _ultimoLootCombate = null;
    _ultimoGanhoXp = null;

    final rng = Rng(partida.semente, avancos: partida.contadorRng);
    switch (destino.tipo) {
      case TipoSala.combate:
      case TipoSala.elite:
        final conteudo = destino.monstro ?? monstroFixoConteudo;
        ref.read(metaProvider.notifier).registrarVista(conteudo.nome);
        final monstro = combate.criarMonstro(
          conteudo,
          destino.andar,
          elite: destino.tipo == TipoSala.elite,
          rng: rng,
        );
        _combateAtual = combate.iniciarCombate(
          heroi: heroiAtualizado,
          monstro: monstro,
          andar: destino.andar,
          feiticosRestantes: feiticos,
          rng: rng,
        );
      case TipoSala.chefe:
        final conteudoChefe =
            partida.chefe ??
            ConteudoChefe(
              monstro: destino.monstro ?? monstroFixoConteudo,
              falasFases: const [],
            );
        ref
            .read(metaProvider.notifier)
            .registrarVista(conteudoChefe.monstro.nome);
        final chefe = combate.criarChefe(conteudoChefe, destino.andar);
        _combateAtual = combate.iniciarCombate(
          heroi: heroiAtualizado,
          monstro: chefe,
          andar: destino.andar,
          feiticosRestantes: feiticos,
          rng: rng,
        );
      case TipoSala.fogueira:
      case TipoSala.evento:
      case TipoSala.bau:
        break;
    }

    final atualizada = partida.copyWith(
      contadorRng: rng.avancos,
      salaAtualAndar: destino.andar,
      salaAtualColuna: destino.coluna,
      heroi: heroiAtualizado,
      feiticosRestantes: feiticos,
    );
    _atualizarEstado(atualizada, forcarNotificacao: true);
  }

  Mapa _materializarAndar(Mapa mapa, int andar, Andar conteudo) {
    final salasAtualizadas = List<Sala>.unmodifiable([
      for (final sala in mapa.salas)
        if (sala.andar == andar)
          _aplicarConteudoSala(sala, conteudo.salaNoIndice(sala.coluna))
        else
          sala,
    ]);
    return mapa.copyWith(salas: salasAtualizadas);
  }

  Sala _aplicarConteudoSala(Sala sala, ConteudoSala? conteudo) {
    if (conteudo == null) {
      return sala;
    }
    if (sala.tipo.temMonstro && conteudo.monstro != null) {
      return sala.copyWith(monstro: conteudo.monstro);
    }
    if (sala.tipo == TipoSala.evento && conteudo.evento != null) {
      return sala.copyWith(evento: conteudo.evento);
    }
    return sala;
  }

  ResumoPartida _montarResumo(Partida partida) {
    final equipamento = partida.heroi.equipamento;
    final itens = <String>[
      if (equipamento.arma != null) equipamento.arma!.nome,
      if (equipamento.armadura != null) equipamento.armadura!.nome,
      if (equipamento.amuleto != null) equipamento.amuleto!.nome,
      for (final item in partida.heroi.mochila) item.nome,
    ];
    return ResumoPartida(
      itens: List<String>.unmodifiable(itens),
      feiticosMarcantes: List<String>.unmodifiable(partida.feiticosMarcantes),
      monstrosDerrotados: List<String>.unmodifiable(partida.monstrosDerrotados),
    );
  }

  /// Remove a partida salva do estado e do armazenamento local.
  void apagarPartidaSalva() {
    ref.read(partidaSalvaProvider.notifier).definir(null);
    final save = ref.read(saveProvider);
    if (save != null) {
      unawaited(save.apagarPartida());
    }
  }

  /// Restaura a partida salva em memória/disco e re-agenda conteúdo não salvo.
  bool continuarPartidaSalva() {
    final salva =
        ref.read(partidaSalvaProvider) ??
        ref.read(saveProvider)?.lerPartidaSalva();
    if (salva == null) {
      return state != null && !state!.terminada;
    }

    final partida = salva.partida;
    if (partida.terminada) {
      apagarPartidaSalva();
      return false;
    }

    _feiticosLancados
      ..clear()
      ..addAll(salva.feiticos);
    _combateAtual = null;
    _ultimosEventos = const [];
    _ultimoLootCombate = null;
    _ultimoOuroCombate = 0;
    _ultimoResumoFim = null;
    _carregandoSala = false;
    _resolvendo = false;
    _julgando = false;

    final prefetch = Prefetch(
      fonte: ref.read(fonteConteudoProvider),
      local: ref.read(fonteLocalProvider),
    );
    _prefetch = prefetch;

    final salaAtual = partida.salaAtual;
    final proximoAndar = salaAtual == null
        ? Regras.andarInicial
        : (salaAtual.resolvida ? salaAtual.andar + 1 : salaAtual.andar);

    if (proximoAndar <= Regras.andarPreChefe) {
      final precisaGerar = partida.mapa
          .salasDoAndar(proximoAndar)
          .any(
            (s) =>
                (s.tipo.temMonstro && s.monstro == null) ||
                (s.tipo == TipoSala.evento && s.evento == null),
          );
      if (precisaGerar) {
        prefetch.agendarAndar(proximoAndar, partida.mapa);
      }
    }
    if (proximoAndar >= 6 && partida.chefe == null) {
      prefetch.agendarChefe(_montarResumo(partida));
    }

    _atualizarEstado(partida, forcarNotificacao: true);
    return true;
  }

  void _salvarPartidaAtual(Partida partida) {
    if (partida.terminada) {
      apagarPartidaSalva();
      return;
    }
    final salva = PartidaSalva(
      partida: partida,
      feiticos: List<resumo_fim.FeiticoRegistrado>.unmodifiable(
        _feiticosLancados,
      ),
    );
    ref.read(partidaSalvaProvider.notifier).definir(salva);
    final save = ref.read(saveProvider);
    if (save != null) {
      unawaited(save.salvarPartida(partida, feiticos: salva.feiticos));
    }
  }

  void _atualizarEstado(Partida? novoEstado, {bool forcarNotificacao = false}) {
    if (_descartado) {
      return;
    }
    _forcarNotificacao = forcarNotificacao;
    try {
      state = novoEstado;
    } finally {
      _forcarNotificacao = false;
    }
  }
}

/// Controlador em memória do snapshot persistido da partida para exibir **Continuar**.
class PartidaSalvaController extends Notifier<PartidaSalva?> {
  @override
  PartidaSalva? build() =>
      ref.read(partidaSalvaInicialProvider) ??
      ref.read(saveProvider)?.lerPartidaSalva();

  /// Atualiza o snapshot salvo observado pela tela inicial.
  void definir(PartidaSalva? valor) {
    state = valor;
  }
}

/// Provider global da partida salva disponível para retomada.
final partidaSalvaProvider =
    NotifierProvider<PartidaSalvaController, PartidaSalva?>(
      PartidaSalvaController.new,
    );

/// Provider global da partida atual (`null` quando o jogador está fora de partida).
final partidaProvider = NotifierProvider<PartidaController, Partida?>(
  PartidaController.new,
);
