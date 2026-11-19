import 'dart:math';

import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/monstro.dart';
import 'package:masmorra_viva/game/modelos/status.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';

/// Resultado geral de um combate em andamento ou finalizado.
enum ResultadoCombate { emAndamento, vitoria, derrota, fuga }

/// Categorias de eventos gerados pelo motor de combate para log e animação.
enum TipoEventoCombate {
  danoNoMonstro,
  danoNoHeroi,
  critico,
  cura,
  defesa,
  statusAplicado,
  statusTick,
  statusExpirou,
  atordoadoPulou,
  trocaFase,
  segundaChance,
  morteMonstro,
  morteHeroi,
  fuga,
}

/// Evento imutável produzido durante a resolução de uma ação de combate.
class EventoCombate {
  /// Cria um evento de combate com [tipo] e metadados opcionais.
  const EventoCombate({
    required this.tipo,
    this.valor,
    this.status,
    this.fase,
    this.descricao,
  });

  /// Evento de dano causado pelo herói ou por efeito ao monstro.
  const EventoCombate.danoNoMonstro(int valor, {String? descricao})
    : this(
        tipo: TipoEventoCombate.danoNoMonstro,
        valor: valor,
        descricao: descricao,
      );

  /// Evento de dano sofrido pelo herói na vida.
  const EventoCombate.danoNoHeroi(int valor, {String? descricao})
    : this(
        tipo: TipoEventoCombate.danoNoHeroi,
        valor: valor,
        descricao: descricao,
      );

  /// Evento marcando um acerto crítico.
  const EventoCombate.critico({int? valor, String? descricao})
    : this(tipo: TipoEventoCombate.critico, valor: valor, descricao: descricao);

  /// Evento de recuperação de vida do herói.
  const EventoCombate.cura(int valor, {String? descricao})
    : this(tipo: TipoEventoCombate.cura, valor: valor, descricao: descricao);

  /// Evento indicando que o herói assumiu postura defensiva.
  const EventoCombate.defesa({String? descricao})
    : this(tipo: TipoEventoCombate.defesa, descricao: descricao);

  /// Evento de aplicação ou renovação de um status temporário.
  const EventoCombate.statusAplicado(
    TipoStatus status, {
    int? valor,
    String? descricao,
  }) : this(
         tipo: TipoEventoCombate.statusAplicado,
         valor: valor,
         status: status,
         descricao: descricao,
       );

  /// Evento de efeito contínuo de status no turno.
  const EventoCombate.statusTick(
    TipoStatus status, {
    int? valor,
    String? descricao,
  }) : this(
         tipo: TipoEventoCombate.statusTick,
         valor: valor,
         status: status,
         descricao: descricao,
       );

  /// Evento de encerramento ou remoção de um status.
  const EventoCombate.statusExpirou(TipoStatus status, {String? descricao})
    : this(
        tipo: TipoEventoCombate.statusExpirou,
        status: status,
        descricao: descricao,
      );

  /// Evento indicando que o monstro perdeu o turno por estar atordoado.
  const EventoCombate.atordoadoPulou({String? descricao})
    : this(tipo: TipoEventoCombate.atordoadoPulou, descricao: descricao);

  /// Evento de transição de fase do chefe.
  const EventoCombate.trocaFase(int fase, {String? descricao})
    : this(tipo: TipoEventoCombate.trocaFase, fase: fase, descricao: descricao);

  /// Evento de ativação de Segunda Chance salvando o herói da derrota.
  const EventoCombate.segundaChance(int valor, {String? descricao})
    : this(
        tipo: TipoEventoCombate.segundaChance,
        valor: valor,
        descricao: descricao,
      );

  /// Evento indicando que o monstro chegou a 0 PV.
  const EventoCombate.morteMonstro({String? descricao})
    : this(tipo: TipoEventoCombate.morteMonstro, descricao: descricao);

  /// Evento indicando que o herói chegou a 0 PV.
  const EventoCombate.morteHeroi({String? descricao})
    : this(tipo: TipoEventoCombate.morteHeroi, descricao: descricao);

  /// Evento indicando fuga bem-sucedida do combate.
  const EventoCombate.fuga({String? descricao})
    : this(tipo: TipoEventoCombate.fuga, descricao: descricao);

  /// Categoria do evento ocorrido.
  final TipoEventoCombate tipo;

  /// Valor numérico associado (dano, cura, escudo ou duração).
  final int? valor;

  /// Tipo de status envolvido, quando aplicável.
  final TipoStatus? status;

  /// Número da fase atingida pelo chefe, quando aplicável.
  final int? fase;

  /// Descrição curta do evento em PT-BR para narração.
  final String? descricao;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EventoCombate &&
          runtimeType == other.runtimeType &&
          tipo == other.tipo &&
          valor == other.valor &&
          status == other.status &&
          fase == other.fase &&
          descricao == other.descricao;

  @override
  int get hashCode => Object.hash(tipo, valor, status, fase, descricao);
}

/// Estado imutável completo de um combate em andamento ou encerrado.
class EstadoCombate {
  /// Cria um estado de combate com todos os participantes e histórico.
  EstadoCombate({
    required this.heroi,
    required this.monstro,
    required this.andar,
    this.turno = 1,
    List<EventoCombate> log = const [],
    this.resultado = ResultadoCombate.emAndamento,
    this.defendendo = false,
    this.feiticosRestantes = Regras.feiticosBase,
  }) : log = List<EventoCombate>.unmodifiable(log);

  /// Estado atual do herói no combate.
  final Heroi heroi;

  /// Estado atual do monstro ou chefe enfrentado.
  final Monstro monstro;

  /// Andar da masmorra em que o combate ocorre.
  final int andar;

  /// Número do turno atual (base 1).
  final int turno;

  /// Histórico acumulado de eventos desde o início do combate.
  final List<EventoCombate> log;

  /// Situação atual do combate.
  final ResultadoCombate resultado;

  /// Indica se o próximo golpe recebido pelo herói será reduzido pela metade.
  final bool defendendo;

  /// Quantidade de Feitiços Livres ainda disponíveis neste combate.
  final int feiticosRestantes;

  /// Retorna uma cópia imutável com os campos informados alterados.
  EstadoCombate copyWith({
    Heroi? heroi,
    Monstro? monstro,
    int? andar,
    int? turno,
    List<EventoCombate>? log,
    ResultadoCombate? resultado,
    bool? defendendo,
    int? feiticosRestantes,
  }) {
    return EstadoCombate(
      heroi: heroi ?? this.heroi,
      monstro: monstro ?? this.monstro,
      andar: andar ?? this.andar,
      turno: turno ?? this.turno,
      log: log ?? this.log,
      resultado: resultado ?? this.resultado,
      defendendo: defendendo ?? this.defendendo,
      feiticosRestantes: feiticosRestantes ?? this.feiticosRestantes,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EstadoCombate &&
          runtimeType == other.runtimeType &&
          heroi == other.heroi &&
          monstro == other.monstro &&
          andar == other.andar &&
          turno == other.turno &&
          _listasIguais(log, other.log) &&
          resultado == other.resultado &&
          defendendo == other.defendendo &&
          feiticosRestantes == other.feiticosRestantes;

  @override
  int get hashCode => Object.hash(
    heroi,
    monstro,
    andar,
    turno,
    Object.hashAll(log),
    resultado,
    defendendo,
    feiticosRestantes,
  );
}

/// Par imutável contendo o estado resultante e os eventos recém-emitidos.
class ResultadoAcao {
  /// Cria o resultado de uma ação de combate.
  ResultadoAcao({required this.estado, List<EventoCombate> eventos = const []})
    : eventos = List<EventoCombate>.unmodifiable(eventos);

  /// Novo estado após a execução da ação.
  final EstadoCombate estado;

  /// Eventos emitidos apenas por esta chamada, em ordem cronológica.
  final List<EventoCombate> eventos;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResultadoAcao &&
          runtimeType == other.runtimeType &&
          estado == other.estado &&
          _listasIguais(eventos, other.eventos);

  @override
  int get hashCode => Object.hash(estado, Object.hashAll(eventos));
}

/// Instancia um [Monstro] calculando seus atributos a partir do [andar].
Monstro criarMonstro(ConteudoMonstro conteudo, int andar) {
  final pv = Regras.pvMonstro(andar);
  return Monstro(
    conteudo: conteudo,
    pv: pv,
    pvMax: pv,
    atq: Regras.atqMonstro(andar),
    def: Regras.defMonstro(andar),
  );
}

/// Instancia o chefe final no [andar] informado com multiplicadores de chefe.
Monstro criarChefe(ConteudoChefe conteudo, [int andar = Regras.andarChefe]) {
  final pv = (Regras.pvMonstro(andar) * Regras.multPvChefe).round();
  return Monstro(
    conteudo: conteudo.monstro,
    pv: pv,
    pvMax: pv,
    atq: Regras.atqMonstro(andar) + Regras.bonusAtqChefe,
    def: Regras.defMonstro(andar),
    ehChefe: true,
    fase: Regras.faseInicial,
    falasChefe: List<String>.unmodifiable(conteudo.falasFases),
  );
}

/// Verifica e aplica transições de fase do chefe após redução de vida.
///
/// Transições são monotônicas e avaliadas em ordem (fase 2 -> fase 3),
/// permitindo emitir ambas no mesmo golpe se cruzar os dois limiares.
({Monstro monstro, List<EventoCombate> eventos}) verificarTrocaFaseChefe(
  Monstro monstro,
) {
  if (!monstro.ehChefe || monstro.pv <= 0 || monstro.pvMax <= 0) {
    return (monstro: monstro, eventos: const []);
  }

  var atual = monstro;
  final eventos = <EventoCombate>[];

  if (atual.fase < Regras.fase2 &&
      atual.pv <= atual.pvMax * Regras.limiarFase2) {
    atual = atual.copyWith(
      fase: Regras.fase2,
      atq: atual.atq + Regras.bonusAtqFase2,
    );
    eventos.add(
      EventoCombate.trocaFase(
        Regras.fase2,
        descricao: _falaFaseChefe(atual, Regras.fase2),
      ),
    );
  }

  if (atual.fase < Regras.fase3 &&
      atual.pv <= atual.pvMax * Regras.limiarFase3) {
    atual = atual.copyWith(
      fase: Regras.fase3,
      atq: atual.atq + (Regras.bonusAtqFase3 - Regras.bonusAtqFase2),
    );
    eventos.add(
      EventoCombate.trocaFase(
        Regras.fase3,
        descricao: _falaFaseChefe(atual, Regras.fase3),
      ),
    );
  }

  return (monstro: atual, eventos: List<EventoCombate>.unmodifiable(eventos));
}

/// Cria o [EstadoCombate] inicial para um encontro no [andar] informado.
EstadoCombate iniciarCombate({
  required Heroi heroi,
  required Monstro monstro,
  required int andar,
  required int feiticosRestantes,
}) {
  return EstadoCombate(
    heroi: heroi,
    monstro: monstro,
    andar: andar,
    feiticosRestantes: feiticosRestantes,
  );
}

/// Substitui ou adiciona [novo] em [atuais] mantendo apenas uma instância por [TipoStatus].
List<StatusAtivo> mesclarStatus(List<StatusAtivo> atuais, StatusAtivo novo) {
  return List<StatusAtivo>.unmodifiable([
    for (final ativo in atuais)
      if (ativo.tipo != novo.tipo) ativo,
    novo,
  ]);
}

/// Aplica ou renova um [status] no monstro (`noMonstro: true`) ou no herói (`noMonstro: false`).
ResultadoAcao aplicarStatus(
  EstadoCombate estado, {
  required StatusAtivo status,
  required bool noMonstro,
}) {
  if (estado.resultado != ResultadoCombate.emAndamento) {
    return ResultadoAcao(estado: estado);
  }
  if (status.tipo == TipoStatus.escudo && status.valor <= 0) {
    return ResultadoAcao(estado: estado);
  }
  if (status.tipo != TipoStatus.escudo && status.turnosRestantes <= 0) {
    return ResultadoAcao(estado: estado);
  }

  final evento = EventoCombate.statusAplicado(
    status.tipo,
    valor: status.valor > 0 ? status.valor : status.turnosRestantes,
    descricao: _descricaoStatusAplicado(status, noMonstro: noMonstro),
  );

  final novoEstado = noMonstro
      ? estado.copyWith(
          monstro: estado.monstro.copyWith(
            status: mesclarStatus(estado.monstro.status, status),
          ),
          log: [...estado.log, evento],
        )
      : estado.copyWith(
          heroi: estado.heroi.copyWith(
            status: mesclarStatus(estado.heroi.status, status),
          ),
          log: [...estado.log, evento],
        );

  return ResultadoAcao(estado: novoEstado, eventos: [evento]);
}

/// Executa o ataque básico do herói e, se o monstro sobreviver, o turno do monstro.
ResultadoAcao atacar(EstadoCombate estado, Rng rng) {
  if (estado.resultado != ResultadoCombate.emAndamento) {
    return ResultadoAcao(estado: estado);
  }

  var heroiAtual = estado.heroi;
  final bonusSorte = heroiAtual.temEfeito(EfeitoItem.sorte)
      ? Regras.bonusD6Sorte
      : 0;
  final dano = max(
    Regras.danoMinimo,
    heroiAtual.atqEfetivo + rng.d6() + bonusSorte - estado.monstro.def,
  );
  final novoPvMonstro = max(0, estado.monstro.pv - dano);
  final monstroAtualizado = estado.monstro.copyWith(pv: novoPvMonstro);

  final eventosHeroi = <EventoCombate>[
    EventoCombate.danoNoMonstro(
      dano,
      descricao: 'Você atacou e causou $dano de dano.',
    ),
  ];

  if (heroiAtual.temEfeito(EfeitoItem.rouboVida)) {
    final curaRoubo = max(
      Regras.minRouboVida,
      (dano * Regras.fracaoRouboVida).round(),
    );
    final novoPvHeroi = min(heroiAtual.pvMax, heroiAtual.pv + curaRoubo);
    final curado = novoPvHeroi - heroiAtual.pv;
    if (curado > 0) {
      heroiAtual = heroiAtual.copyWith(pv: novoPvHeroi);
      eventosHeroi.add(
        EventoCombate.cura(
          curado,
          descricao: 'Roubo de vida recuperou $curado de vida.',
        ),
      );
    }
  }

  if (novoPvMonstro <= 0) {
    eventosHeroi.add(
      EventoCombate.morteMonstro(
        descricao: '${monstroAtualizado.conteudo.nome} foi derrotado.',
      ),
    );
    final estadoVitoria = estado.copyWith(
      heroi: heroiAtual,
      monstro: monstroAtualizado,
      resultado: ResultadoCombate.vitoria,
      log: [...estado.log, ...eventosHeroi],
    );
    return ResultadoAcao(estado: estadoVitoria, eventos: eventosHeroi);
  }

  final posFase = verificarTrocaFaseChefe(monstroAtualizado);
  var monstroPosHeroi = posFase.monstro;
  eventosHeroi.addAll(posFase.eventos);

  if (heroiAtual.temEfeito(EfeitoItem.queimar) &&
      rng.chance(Regras.chanceItemQueimar)) {
    const statusQueimar = StatusAtivo(
      tipo: TipoStatus.queimando,
      valor: Regras.danoItemQueimar,
      turnosRestantes: Regras.turnosItemQueimar,
    );
    monstroPosHeroi = monstroPosHeroi.copyWith(
      status: mesclarStatus(monstroPosHeroi.status, statusQueimar),
    );
    eventosHeroi.add(
      EventoCombate.statusAplicado(
        TipoStatus.queimando,
        valor: Regras.danoItemQueimar,
        descricao: _descricaoStatusAplicado(statusQueimar, noMonstro: true),
      ),
    );
  }

  if (heroiAtual.temEfeito(EfeitoItem.congelar) &&
      rng.chance(Regras.chanceItemCongelar)) {
    const statusCongelar = StatusAtivo(
      tipo: TipoStatus.atordoado,
      turnosRestantes: Regras.turnosItemCongelar,
    );
    monstroPosHeroi = monstroPosHeroi.copyWith(
      status: mesclarStatus(monstroPosHeroi.status, statusCongelar),
    );
    eventosHeroi.add(
      EventoCombate.statusAplicado(
        TipoStatus.atordoado,
        valor: Regras.turnosItemCongelar,
        descricao: _descricaoStatusAplicado(statusCongelar, noMonstro: true),
      ),
    );
  }

  final estadoPosHeroi = estado.copyWith(
    heroi: heroiAtual,
    monstro: monstroPosHeroi,
    log: [...estado.log, ...eventosHeroi],
  );
  final resposta = turnoMonstro(estadoPosHeroi, rng);
  return ResultadoAcao(
    estado: resposta.estado,
    eventos: [...eventosHeroi, ...resposta.eventos],
  );
}

/// Aplica apenas a postura defensiva do herói (sem rodar o turno do monstro).
ResultadoAcao defender(EstadoCombate estado) {
  if (estado.resultado != ResultadoCombate.emAndamento) {
    return ResultadoAcao(estado: estado);
  }

  final novoPv = min(estado.heroi.pvMax, estado.heroi.pv + Regras.curaDefender);
  final curado = novoPv - estado.heroi.pv;
  final heroiAtualizado = estado.heroi.copyWith(pv: novoPv);

  final eventos = <EventoCombate>[
    const EventoCombate.defesa(descricao: 'Você assumiu postura defensiva.'),
    if (curado > 0)
      EventoCombate.cura(
        curado,
        descricao: 'Você recuperou $curado de vida ao defender.',
      ),
  ];

  final novoEstado = estado.copyWith(
    heroi: heroiAtualizado,
    defendendo: true,
    log: [...estado.log, ...eventos],
  );
  return ResultadoAcao(estado: novoEstado, eventos: eventos);
}

/// Executa a ação completa de defender: postura do herói seguida do turno do monstro.
ResultadoAcao executarDefender(EstadoCombate estado, Rng rng) {
  if (estado.resultado != ResultadoCombate.emAndamento) {
    return ResultadoAcao(estado: estado);
  }
  final acaoDefesa = defender(estado);
  final resposta = turnoMonstro(acaoDefesa.estado, rng);
  return ResultadoAcao(
    estado: resposta.estado,
    eventos: [...acaoDefesa.eventos, ...resposta.eventos],
  );
}

/// Usa uma poção do herói (sem rodar o turno do monstro); ignora se não houver poções.
ResultadoAcao usarPocao(EstadoCombate estado) {
  if (estado.resultado != ResultadoCombate.emAndamento ||
      estado.heroi.pocoes <= 0) {
    return ResultadoAcao(estado: estado);
  }

  final curaBruta = (estado.heroi.pvMax * Regras.curaPocaoFracao).round();
  final novoPv = min(estado.heroi.pvMax, estado.heroi.pv + curaBruta);
  final curado = novoPv - estado.heroi.pv;
  final heroiAtualizado = estado.heroi.copyWith(
    pv: novoPv,
    pocoes: estado.heroi.pocoes - 1,
  );

  final evento = EventoCombate.cura(
    curado,
    descricao: 'Você bebeu uma poção e recuperou $curado de vida.',
  );

  final novoEstado = estado.copyWith(
    heroi: heroiAtualizado,
    log: [...estado.log, evento],
  );
  return ResultadoAcao(estado: novoEstado, eventos: [evento]);
}

/// Executa a ação completa de usar poção seguida do turno do monstro.
ResultadoAcao executarUsarPocao(EstadoCombate estado, Rng rng) {
  if (estado.resultado != ResultadoCombate.emAndamento ||
      estado.heroi.pocoes <= 0) {
    return ResultadoAcao(estado: estado);
  }
  final acaoPocao = usarPocao(estado);
  final resposta = turnoMonstro(acaoPocao.estado, rng);
  return ResultadoAcao(
    estado: resposta.estado,
    eventos: [...acaoPocao.eventos, ...resposta.eventos],
  );
}

/// Resolve o turno do monstro: tick de queimando, checagem de atordoamento e ataque.
ResultadoAcao turnoMonstro(EstadoCombate estado, Rng rng) {
  if (estado.resultado != ResultadoCombate.emAndamento) {
    return ResultadoAcao(estado: estado);
  }

  final eventos = <EventoCombate>[];
  var monstroAtual = estado.monstro;
  var heroiAtual = estado.heroi;

  // 1. Início do turno: tick de queimando e verificação de morte por queimadura.
  final queimando = _buscarStatus(monstroAtual.status, TipoStatus.queimando);
  if (queimando != null) {
    final danoQueimar = max(Regras.danoMinimo, queimando.valor);
    final novoPvMonstro = max(0, monstroAtual.pv - danoQueimar);
    eventos.add(
      EventoCombate.statusTick(
        TipoStatus.queimando,
        valor: danoQueimar,
        descricao:
            '${monstroAtual.conteudo.nome} sofreu $danoQueimar de dano por queimadura.',
      ),
    );
    final posQueimar = _decrementarStatus(
      monstroAtual.status,
      TipoStatus.queimando,
    );
    if (posQueimar.expirado != null) {
      eventos.add(posQueimar.expirado!);
    }
    monstroAtual = monstroAtual.copyWith(
      pv: novoPvMonstro,
      status: posQueimar.status,
    );
    if (novoPvMonstro <= 0) {
      eventos.add(
        EventoCombate.morteMonstro(
          descricao: '${monstroAtual.conteudo.nome} caiu em chamas.',
        ),
      );
      final estadoVitoria = estado.copyWith(
        monstro: monstroAtual,
        resultado: ResultadoCombate.vitoria,
        log: [...estado.log, ...eventos],
      );
      return ResultadoAcao(estado: estadoVitoria, eventos: eventos);
    }
    final posFase = verificarTrocaFaseChefe(monstroAtual);
    monstroAtual = posFase.monstro;
    eventos.addAll(posFase.eventos);
  }

  // 2. Se atordoado, perde o ataque e consome 1 turno de atordoado e enfraquecido.
  final atordoado = _buscarStatus(monstroAtual.status, TipoStatus.atordoado);
  if (atordoado != null) {
    eventos.add(
      EventoCombate.atordoadoPulou(
        descricao:
            '${monstroAtual.conteudo.nome} está atordoado e perdeu o turno.',
      ),
    );
    final posAtordoado = _decrementarStatus(
      monstroAtual.status,
      TipoStatus.atordoado,
    );
    if (posAtordoado.expirado != null) {
      eventos.add(posAtordoado.expirado!);
    }
    final posEnfraquecido = _decrementarStatus(
      posAtordoado.status,
      TipoStatus.enfraquecido,
    );
    if (posEnfraquecido.expirado != null) {
      eventos.add(posEnfraquecido.expirado!);
    }
    monstroAtual = monstroAtual.copyWith(status: posEnfraquecido.status);

    final estadoPosPulo = estado.copyWith(
      monstro: monstroAtual,
      turno: estado.turno + 1,
      log: [...estado.log, ...eventos],
    );
    return ResultadoAcao(estado: estadoPosPulo, eventos: eventos);
  }

  // 3. Ataque do monstro considerando enfraquecido, postura defensiva e escudo.
  final enfraquecido = _buscarStatus(
    monstroAtual.status,
    TipoStatus.enfraquecido,
  );
  final atqEfetivo = enfraquecido != null
      ? (monstroAtual.atq * Regras.fatorEnfraquecido).round()
      : monstroAtual.atq;

  final danoBruto = max(
    Regras.danoMinimo,
    atqEfetivo +
        _rolarD6Monstro(monstroAtual, rng) -
        Regras.ajusteDanoMonstro -
        heroiAtual.defEfetiva,
  );
  final danoAposDefesa = estado.defendendo
      ? danoBruto ~/ Regras.divisorDefender
      : danoBruto;

  final posEscudo = _absorverComEscudo(heroiAtual.status, danoAposDefesa);
  final danoNaVida = posEscudo.danoRestante;
  final novoPvHeroi = max(0, heroiAtual.pv - danoNaVida);

  heroiAtual = heroiAtual.copyWith(pv: novoPvHeroi, status: posEscudo.status);
  eventos.add(
    EventoCombate.danoNoHeroi(
      danoNaVida,
      descricao: '${monstroAtual.conteudo.nome} causou $danoNaVida de dano.',
    ),
  );
  if (posEscudo.quebrouEscudo) {
    eventos.add(
      EventoCombate.statusExpirou(
        TipoStatus.escudo,
        descricao: _descricaoStatusExpirou(TipoStatus.escudo),
      ),
    );
  }

  final posEnfraquecido = _decrementarStatus(
    monstroAtual.status,
    TipoStatus.enfraquecido,
  );
  if (posEnfraquecido.expirado != null) {
    eventos.add(posEnfraquecido.expirado!);
  }
  monstroAtual = monstroAtual.copyWith(status: posEnfraquecido.status);

  if (novoPvHeroi <= 0 &&
      heroiAtual.temEfeito(EfeitoItem.segundaChance) &&
      !heroiAtual.segundaChanceUsada) {
    final pvRecuperado = max(
      Regras.danoMinimo,
      (heroiAtual.pvMax * Regras.fracaoSegundaChance).round(),
    );
    heroiAtual = heroiAtual.copyWith(
      pv: pvRecuperado,
      segundaChanceUsada: true,
    );
    eventos.add(
      EventoCombate.segundaChance(
        pvRecuperado,
        descricao: 'Segunda chance salvou você com $pvRecuperado de vida.',
      ),
    );
  }

  if (heroiAtual.pv <= 0) {
    eventos.add(
      const EventoCombate.morteHeroi(descricao: 'Você foi derrotado.'),
    );
    final estadoDerrota = estado.copyWith(
      heroi: heroiAtual,
      monstro: monstroAtual,
      defendendo: false,
      resultado: ResultadoCombate.derrota,
      log: [...estado.log, ...eventos],
    );
    return ResultadoAcao(estado: estadoDerrota, eventos: eventos);
  }

  if (heroiAtual.temEfeito(EfeitoItem.espinhos)) {
    final novoPvMonstro = max(0, monstroAtual.pv - Regras.danoEspinhos);
    monstroAtual = monstroAtual.copyWith(pv: novoPvMonstro);
    eventos.add(
      EventoCombate.danoNoMonstro(
        Regras.danoEspinhos,
        descricao:
            'Espinhos devolveram ${Regras.danoEspinhos} de dano a ${monstroAtual.conteudo.nome}.',
      ),
    );
    if (novoPvMonstro <= 0) {
      eventos.add(
        EventoCombate.morteMonstro(
          descricao: '${monstroAtual.conteudo.nome} foi derrotado.',
        ),
      );
      final estadoVitoria = estado.copyWith(
        heroi: heroiAtual,
        monstro: monstroAtual,
        defendendo: false,
        resultado: ResultadoCombate.vitoria,
        log: [...estado.log, ...eventos],
      );
      return ResultadoAcao(estado: estadoVitoria, eventos: eventos);
    }
    final posFase = verificarTrocaFaseChefe(monstroAtual);
    monstroAtual = posFase.monstro;
    eventos.addAll(posFase.eventos);
  }

  final proximoEstado = estado.copyWith(
    heroi: heroiAtual,
    monstro: monstroAtual,
    defendendo: false,
    turno: estado.turno + 1,
    log: [...estado.log, ...eventos],
  );
  return ResultadoAcao(estado: proximoEstado, eventos: eventos);
}

int _rolarD6Monstro(Monstro monstro, Rng rng) {
  if (monstro.ehChefe && monstro.fase >= Regras.fase3) {
    var melhor = rng.d6();
    for (var i = 1; i < Regras.rolagensD6Fase3; i++) {
      melhor = max(melhor, rng.d6());
    }
    return melhor;
  }
  return rng.d6();
}

String _falaFaseChefe(Monstro monstro, int fase) {
  if (fase >= 1 &&
      monstro.falasChefe.length >= fase &&
      monstro.falasChefe[fase - 1].isNotEmpty) {
    return monstro.falasChefe[fase - 1];
  }
  return '${monstro.conteudo.nome} entrou na fase $fase.';
}

StatusAtivo? _buscarStatus(List<StatusAtivo> lista, TipoStatus tipo) {
  for (final ativo in lista) {
    if (ativo.tipo == tipo) {
      return ativo;
    }
  }
  return null;
}

({List<StatusAtivo> status, EventoCombate? expirado}) _decrementarStatus(
  List<StatusAtivo> atuais,
  TipoStatus tipo,
) {
  EventoCombate? expirado;
  final atualizados = <StatusAtivo>[];
  for (final ativo in atuais) {
    if (ativo.tipo != tipo) {
      atualizados.add(ativo);
      continue;
    }
    final restantes = ativo.turnosRestantes - 1;
    if (restantes > 0) {
      atualizados.add(ativo.copyWith(turnosRestantes: restantes));
    } else {
      expirado ??= EventoCombate.statusExpirou(
        tipo,
        descricao: _descricaoStatusExpirou(tipo),
      );
    }
  }
  return (
    status: List<StatusAtivo>.unmodifiable(atualizados),
    expirado: expirado,
  );
}

({List<StatusAtivo> status, int danoRestante, bool quebrouEscudo})
_absorverComEscudo(List<StatusAtivo> atuais, int dano) {
  var restante = dano;
  var quebrou = false;
  final atualizados = <StatusAtivo>[];
  for (final ativo in atuais) {
    if (ativo.tipo != TipoStatus.escudo || restante <= 0) {
      atualizados.add(ativo);
      continue;
    }
    final absorvido = min(restante, ativo.valor);
    restante -= absorvido;
    final novoValor = ativo.valor - absorvido;
    if (novoValor > 0) {
      atualizados.add(ativo.copyWith(valor: novoValor));
    } else {
      quebrou = true;
    }
  }
  return (
    status: List<StatusAtivo>.unmodifiable(atualizados),
    danoRestante: restante,
    quebrouEscudo: quebrou,
  );
}

String _descricaoStatusAplicado(StatusAtivo status, {required bool noMonstro}) {
  final alvo = noMonstro ? 'O monstro' : 'Você';
  return switch (status.tipo) {
    TipoStatus.queimando => '$alvo começou a queimar.',
    TipoStatus.atordoado => '$alvo ficou atordoado.',
    TipoStatus.enfraquecido => '$alvo ficou enfraquecido.',
    TipoStatus.escudo => '$alvo recebeu um escudo de ${status.valor}.',
  };
}

String _descricaoStatusExpirou(TipoStatus tipo) {
  return switch (tipo) {
    TipoStatus.queimando => 'As chamas se apagaram.',
    TipoStatus.atordoado => 'O atordoamento passou.',
    TipoStatus.enfraquecido => 'O enfraquecimento passou.',
    TipoStatus.escudo => 'O escudo foi destruído.',
  };
}

bool _listasIguais<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
