import 'dart:math';

import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/monstro.dart';
import 'package:masmorra_viva/game/modelos/status.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/game/tipos.dart';

/// Resultado geral de um combate em andamento ou finalizado.
enum ResultadoCombate { emAndamento, vitoria, derrota, fuga }

/// Tipo da ação planejada pelo monstro para o seu próximo turno.
enum TipoIntencao { ataque, carregar, defender, cura }

/// Intenção anunciada do monstro, visível ao jogador antes de agir.
class Intencao {
  /// Cria uma intenção imutável com [tipo], [valorPrevisto] e [elemento].
  const Intencao({
    required this.tipo,
    this.valorPrevisto = 0,
    this.elemento = Elemento.nenhum,
  });

  /// Ação que o monstro executará no próximo turno.
  final TipoIntencao tipo;

  /// Valor estimado exibido na UI (dano previsto ou cura prevista).
  final int valorPrevisto;

  /// Elemento do golpe quando [tipo] for [TipoIntencao.carregar].
  final Elemento elemento;

  /// Retorna uma cópia com os campos informados alterados.
  Intencao copyWith({
    TipoIntencao? tipo,
    int? valorPrevisto,
    Elemento? elemento,
  }) {
    return Intencao(
      tipo: tipo ?? this.tipo,
      valorPrevisto: valorPrevisto ?? this.valorPrevisto,
      elemento: elemento ?? this.elemento,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Intencao &&
          runtimeType == other.runtimeType &&
          tipo == other.tipo &&
          valorPrevisto == other.valorPrevisto &&
          elemento == other.elemento;

  @override
  int get hashCode => Object.hash(tipo, valorPrevisto, elemento);
}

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
  troca,
  intencao,
  desmaio,
  domado,
  domarFalhou,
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
    this.doMonstro = false,
  });

  /// Evento de dano causado pela criatura ou por efeito ao monstro.
  const EventoCombate.danoNoMonstro(int valor, {String? descricao})
    : this(
        tipo: TipoEventoCombate.danoNoMonstro,
        valor: valor,
        descricao: descricao,
      );

  /// Evento de dano sofrido pela criatura ativa na vida.
  const EventoCombate.danoNoHeroi(
    int valor, {
    String? descricao,
    bool doMonstro = false,
  }) : this(
         tipo: TipoEventoCombate.danoNoHeroi,
         valor: valor,
         descricao: descricao,
         doMonstro: doMonstro,
       );

  /// Evento marcando um acerto crítico ou vantagem elemental.
  const EventoCombate.critico({int? valor, String? descricao})
    : this(tipo: TipoEventoCombate.critico, valor: valor, descricao: descricao);

  /// Evento de recuperação de vida.
  const EventoCombate.cura(
    int valor, {
    String? descricao,
    bool doMonstro = false,
  }) : this(
         tipo: TipoEventoCombate.cura,
         valor: valor,
         descricao: descricao,
         doMonstro: doMonstro,
       );

  /// Evento indicando postura defensiva assumida.
  const EventoCombate.defesa({String? descricao, bool doMonstro = false})
    : this(
        tipo: TipoEventoCombate.defesa,
        descricao: descricao,
        doMonstro: doMonstro,
      );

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

  /// Evento de ativação de Segunda Chance salvando a criatura da queda.
  const EventoCombate.segundaChance(int valor, {String? descricao})
    : this(
        tipo: TipoEventoCombate.segundaChance,
        valor: valor,
        descricao: descricao,
      );

  /// Evento indicando que o monstro chegou a 0 PV.
  const EventoCombate.morteMonstro({String? descricao})
    : this(tipo: TipoEventoCombate.morteMonstro, descricao: descricao);

  /// Evento indicando que toda a equipe foi derrotada.
  const EventoCombate.morteHeroi({String? descricao})
    : this(tipo: TipoEventoCombate.morteHeroi, descricao: descricao);

  /// Evento indicando fuga bem-sucedida do combate.
  const EventoCombate.fuga({String? descricao})
    : this(tipo: TipoEventoCombate.fuga, descricao: descricao);

  /// Evento indicando troca de criatura ativa (manual ou automática após desmaio).
  const EventoCombate.troca({int? valor, String? descricao})
    : this(tipo: TipoEventoCombate.troca, valor: valor, descricao: descricao);

  /// Evento indicando intenção anunciada pelo monstro (ex.: carregando golpe).
  const EventoCombate.intencao({int? valor, String? descricao})
    : this(
        tipo: TipoEventoCombate.intencao,
        valor: valor,
        descricao: descricao,
      );

  /// Evento indicando que a criatura ativa chegou a 0 PV e desmaiou.
  const EventoCombate.desmaio({String? descricao})
    : this(tipo: TipoEventoCombate.desmaio, descricao: descricao);

  /// Evento indicando que o monstro foi domado com sucesso.
  const EventoCombate.domado({String? descricao})
    : this(tipo: TipoEventoCombate.domado, descricao: descricao);

  /// Evento indicando que a tentativa de domar falhou.
  const EventoCombate.domarFalhou({String? descricao})
    : this(tipo: TipoEventoCombate.domarFalhou, descricao: descricao);

  /// Categoria do evento ocorrido.
  final TipoEventoCombate tipo;

  /// Valor numérico associado (dano, cura, escudo, índice ou duração).
  final int? valor;

  /// Tipo de status envolvido, quando aplicável.
  final TipoStatus? status;

  /// Número da fase atingida pelo chefe, quando aplicável.
  final int? fase;

  /// Descrição curta do evento em PT-BR para narração.
  final String? descricao;

  /// True when the monster's own action caused the event (its attack, its
  /// guard or its heal), so the UI can animate the right side.
  final bool doMonstro;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EventoCombate &&
          runtimeType == other.runtimeType &&
          tipo == other.tipo &&
          valor == other.valor &&
          status == other.status &&
          fase == other.fase &&
          descricao == other.descricao &&
          doMonstro == other.doMonstro;

  @override
  int get hashCode =>
      Object.hash(tipo, valor, status, fase, descricao, doMonstro);
}

const Object _ausente = Object();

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
    this.intencao = const Intencao(tipo: TipoIntencao.ataque),
    this.monstroCarregando = false,
    this.monstroDefendendo = false,
    this.domadaPendente,
  }) : log = List<EventoCombate>.unmodifiable(log);

  /// Estado atual do domador e sua equipe no combate.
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

  /// Indica se o próximo golpe recebido pela criatura ativa será reduzido pela metade.
  final bool defendendo;

  /// Quantidade de Feitiços Livres ainda disponíveis neste combate.
  final int feiticosRestantes;

  /// Intenção atual do monstro para o próximo turno.
  final Intencao intencao;

  /// Verdadeiro quando o monstro já anunciou carga e soltará o golpe elemental neste turno.
  final bool monstroCarregando;

  /// Verdadeiro quando o monstro assumiu postura defensiva no turno anterior.
  final bool monstroDefendendo;

  /// Criatura recém-domada aguardando decisão quando a equipe já está cheia.
  final Criatura? domadaPendente;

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
    Intencao? intencao,
    bool? monstroCarregando,
    bool? monstroDefendendo,
    Object? domadaPendente = _ausente,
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
      intencao: intencao ?? this.intencao,
      monstroCarregando: monstroCarregando ?? this.monstroCarregando,
      monstroDefendendo: monstroDefendendo ?? this.monstroDefendendo,
      domadaPendente: identical(domadaPendente, _ausente)
          ? this.domadaPendente
          : domadaPendente as Criatura?,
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
          feiticosRestantes == other.feiticosRestantes &&
          intencao == other.intencao &&
          monstroCarregando == other.monstroCarregando &&
          monstroDefendendo == other.monstroDefendendo &&
          domadaPendente == other.domadaPendente;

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
    intencao,
    monstroCarregando,
    monstroDefendendo,
    domadaPendente,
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

/// Calcula o dano de um golpe com fórmula `max(1, round(atq * poder / 10) + d6 - def)` × tipo.
int calcularDanoGolpe({
  required int atq,
  required int poder,
  required int d6,
  required int def,
  required Elemento elementoGolpe,
  required Elemento elementoDefensor,
}) {
  final base = max(
    Regras.danoMinimo,
    (atq * poder / Regras.divisorPoderGolpe).round() + d6 - def,
  );
  final mult = multiplicadorTipo(elementoGolpe, elementoDefensor);
  return max(Regras.danoMinimo, (base * mult).round());
}

bool _estaFurioso(Monstro monstro) =>
    monstro.traco == Traco.furioso &&
    monstro.pv < monstro.pvMax * Regras.limiarFurioso;

int _atqEfetivoMonstro(Monstro monstro) {
  final enfraquecido = _buscarStatus(monstro.status, TipoStatus.enfraquecido);
  var atq = enfraquecido != null
      ? (monstro.atq * Regras.fatorEnfraquecido).round()
      : monstro.atq;
  if (_estaFurioso(monstro)) {
    atq = (atq * Regras.multFurioso).round();
  }
  return atq;
}

/// Estima o valor previsto exibido na intenção do monstro.
int calcularValorPrevisto(TipoIntencao tipo, Monstro monstro, Heroi heroi) {
  final atqEfetivo = _atqEfetivoMonstro(monstro);
  return switch (tipo) {
    TipoIntencao.ataque => calcularDanoGolpe(
      atq: atqEfetivo,
      poder: Regras.poderGolpeNeutro,
      d6: Regras.mediaD6Intencao,
      def: heroi.defEfetiva,
      elementoGolpe: Elemento.nenhum,
      elementoDefensor: heroi.criaturaAtiva.elemento,
    ),
    TipoIntencao.carregar => calcularDanoGolpe(
      atq: atqEfetivo,
      poder: Regras.poderGolpeForte,
      d6: Regras.mediaD6Intencao,
      def: heroi.defEfetiva,
      elementoGolpe: monstro.elemento,
      elementoDefensor: heroi.criaturaAtiva.elemento,
    ),
    TipoIntencao.defender => 0,
    TipoIntencao.cura => (monstro.pvMax * Regras.fracaoCuraMonstro).round(),
  };
}

/// Sorteia a próxima intenção do [monstro] usando os pesos de [Regras] e [rng].
///
/// A opção [TipoIntencao.cura] só entra no sorteio abaixo de 50% de PV.
Intencao sortearIntencao(Monstro monstro, Heroi heroi, Rng rng) {
  final podeCurar = monstro.pv < monstro.pvMax * Regras.limiarIntencaoCura;
  final pesoCura = podeCurar ? Regras.pesoIntencaoCura : 0;
  final total =
      Regras.pesoIntencaoAtaque +
      Regras.pesoIntencaoCarregar +
      Regras.pesoIntencaoDefender +
      pesoCura;
  final rolagem = rng.inteiro(1, total);

  final TipoIntencao tipo;
  if (rolagem <= Regras.pesoIntencaoAtaque) {
    tipo = TipoIntencao.ataque;
  } else if (rolagem <=
      Regras.pesoIntencaoAtaque + Regras.pesoIntencaoCarregar) {
    tipo = TipoIntencao.carregar;
  } else if (rolagem <=
      Regras.pesoIntencaoAtaque +
          Regras.pesoIntencaoCarregar +
          Regras.pesoIntencaoDefender) {
    tipo = TipoIntencao.defender;
  } else {
    tipo = TipoIntencao.cura;
  }

  return Intencao(
    tipo: tipo,
    valorPrevisto: calcularValorPrevisto(tipo, monstro, heroi),
    elemento: tipo == TipoIntencao.carregar
        ? monstro.elemento
        : Elemento.nenhum,
  );
}

/// Sorteia um [Traco] para o [andar] usando a [rng] da partida.
///
/// Monstros [elite] sempre recebem um traço; comuns usam [Regras.chanceTraco].
Traco? sortearTraco(int andar, Rng rng, {bool elite = false}) {
  if (elite) {
    return rng.escolher(Traco.values);
  }
  return rng.chance(Regras.chanceTraco(andar))
      ? rng.escolher(Traco.values)
      : null;
}

/// Instancia um [Monstro] calculando seus atributos a partir do [andar].
Monstro criarMonstro(
  ConteudoMonstro conteudo,
  int andar, {
  Traco? traco,
  bool elite = false,
  Rng? rng,
}) {
  final pvBase = Regras.pvMonstro(andar);
  final pv = elite ? (pvBase * Regras.multPvElite).round() : pvBase;
  final atq = Regras.atqMonstro(andar) + (elite ? Regras.bonusAtqElite : 0);
  final tracoResolvido =
      traco ?? (rng != null ? sortearTraco(andar, rng, elite: elite) : null);
  return Monstro(
    conteudo: conteudo,
    pv: pv,
    pvMax: pv,
    atq: atq,
    def: Regras.defMonstro(andar),
    elementoAtual: conteudo.elemento,
    traco: tracoResolvido,
    elite: elite,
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
    elementoAtual: conteudo.monstro.elemento,
    ehChefe: true,
    fase: Regras.faseInicial,
    falasChefe: List<String>.unmodifiable(conteudo.falasFases),
  );
}

/// Verifica e aplica transições de fase do chefe após redução de vida.
///
/// Em cada nova fase, o chefe aumenta seu ATQ e avança 1 passo no anel elemental.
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
      elemento: proximoElementoNoAnel(atual.elemento),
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
      elemento: proximoElementoNoAnel(atual.elemento),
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
  Rng? rng,
  Intencao? intencao,
}) {
  final intencaoInicial =
      intencao ??
      (rng != null
          ? sortearIntencao(monstro, heroi, rng)
          : Intencao(
              tipo: TipoIntencao.ataque,
              valorPrevisto: calcularValorPrevisto(
                TipoIntencao.ataque,
                monstro,
                heroi,
              ),
            ));
  return EstadoCombate(
    heroi: heroi,
    monstro: monstro,
    andar: andar,
    feiticosRestantes: feiticosRestantes,
    intencao: intencaoInicial,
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

/// Executa o golpe [indiceGolpe] da criatura ativa e, se o monstro sobreviver, o turno do monstro.
ResultadoAcao golpear(EstadoCombate estado, int indiceGolpe, Rng rng) {
  if (estado.resultado != ResultadoCombate.emAndamento) {
    return ResultadoAcao(estado: estado);
  }

  var heroiAtual = estado.heroi;
  final criatura = heroiAtual.criaturaAtiva;
  final golpes = criatura.golpes;
  if (indiceGolpe < 0 || indiceGolpe >= golpes.length) {
    return ResultadoAcao(estado: estado);
  }

  final golpe = golpes[indiceGolpe];
  if (golpe.ehForte && criatura.recargaForte > 0) {
    return ResultadoAcao(estado: estado);
  }

  final novaRecarga = golpe.ehForte
      ? max(1, golpe.recarga - heroiAtual.reducaoRecarga)
      : max(0, criatura.recargaForte - 1);
  heroiAtual = _atualizarAtiva(
    heroiAtual,
    (c) => c.copyWith(recargaForte: novaRecarga),
  );

  final bonusSorte = heroiAtual.temEfeito(EfeitoItem.sorte)
      ? Regras.bonusD6Sorte
      : 0;
  final danoTipo = calcularDanoGolpe(
    atq: heroiAtual.atqEfetivo,
    poder: golpe.poder,
    d6: rng.d6() + bonusSorte,
    def: estado.monstro.def,
    elementoGolpe: golpe.elemento,
    elementoDefensor: estado.monstro.elemento,
  );
  var dano = estado.monstroDefendendo
      ? max(Regras.danoMinimo, danoTipo ~/ Regras.divisorDefender)
      : danoTipo;
  final blindadoAtivou =
      estado.monstro.traco == Traco.blindado &&
      golpe.elemento == Elemento.nenhum;
  if (blindadoAtivou) {
    dano = max(Regras.danoMinimo, (dano * Regras.fatorBlindado).round());
  }

  final novoPvMonstro = max(0, estado.monstro.pv - dano);
  final monstroAtualizado = estado.monstro.copyWith(pv: novoPvMonstro);

  final eventosHeroi = <EventoCombate>[
    EventoCombate.danoNoMonstro(
      dano,
      descricao: blindadoAtivou
          ? '${criatura.conteudo.nome} usou ${golpe.nome}, mas a casca blindada de ${estado.monstro.conteudo.nome} reduziu o dano para $dano.'
          : '${criatura.conteudo.nome} usou ${golpe.nome} e causou $dano de dano.',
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

  if (estado.monstro.traco == Traco.espinhoso && dano > 0) {
    final danoEspinhos = max(
      Regras.danoMinimo,
      (dano * Regras.fracaoEspinhoso).round(),
    );
    final novoPvHeroi = max(0, heroiAtual.pv - danoEspinhos);
    heroiAtual = heroiAtual.copyWith(pv: novoPvHeroi);
    eventosHeroi.add(
      EventoCombate.danoNoHeroi(
        danoEspinhos,
        descricao: 'Os espinhos devolveram $danoEspinhos de dano.',
      ),
    );
    if (heroiAtual.pv <= 0 &&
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
      eventosHeroi.add(
        EventoCombate.segundaChance(
          pvRecuperado,
          descricao: 'Segunda chance salvou você com $pvRecuperado de vida.',
        ),
      );
    }
    if (heroiAtual.pv <= 0) {
      final nomeCaida = heroiAtual.criaturaAtiva.conteudo.nome;
      eventosHeroi.add(
        EventoCombate.desmaio(descricao: '$nomeCaida desmaiou!'),
      );
      final proxima = heroiAtual.proximaVivaIndex;
      if (proxima != null) {
        heroiAtual = heroiAtual.copyWith(ativa: proxima);
        eventosHeroi.add(
          EventoCombate.troca(
            valor: proxima,
            descricao:
                '${heroiAtual.criaturaAtiva.conteudo.nome} entrou em campo!',
          ),
        );
      } else {
        eventosHeroi.add(
          const EventoCombate.morteHeroi(
            descricao: 'Toda a equipe desmaiou. Você foi derrotado.',
          ),
        );
        final estadoDerrota = estado.copyWith(
          heroi: heroiAtual,
          monstro: monstroAtualizado,
          monstroDefendendo: false,
          resultado: ResultadoCombate.derrota,
          log: [...estado.log, ...eventosHeroi],
        );
        return ResultadoAcao(estado: estadoDerrota, eventos: eventosHeroi);
      }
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
      monstroDefendendo: false,
      resultado: ResultadoCombate.vitoria,
      log: [...estado.log, ...eventosHeroi],
    );
    return ResultadoAcao(estado: estadoVitoria, eventos: eventosHeroi);
  }

  final posFase = verificarTrocaFaseChefe(monstroAtualizado);
  var monstroPosHeroi = posFase.monstro;
  eventosHeroi.addAll(posFase.eventos);

  // Efeitos de item equipados (mantidos do combate original).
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

  // Efeito de status opcional do próprio golpe.
  if (golpe.status != null &&
      golpe.chanceStatus > 0 &&
      rng.chance(golpe.chanceStatus)) {
    final statusGolpe = _statusDoGolpe(golpe.status!);
    monstroPosHeroi = monstroPosHeroi.copyWith(
      status: mesclarStatus(monstroPosHeroi.status, statusGolpe),
    );
    eventosHeroi.add(
      EventoCombate.statusAplicado(
        statusGolpe.tipo,
        valor: statusGolpe.valor > 0
            ? statusGolpe.valor
            : statusGolpe.turnosRestantes,
        descricao: _descricaoStatusAplicado(statusGolpe, noMonstro: true),
      ),
    );
  }

  final estadoPosHeroi = estado.copyWith(
    heroi: heroiAtual,
    monstro: monstroPosHeroi,
    monstroDefendendo: false,
    log: [...estado.log, ...eventosHeroi],
  );
  final resposta = turnoMonstro(estadoPosHeroi, rng);
  return ResultadoAcao(
    estado: resposta.estado,
    eventos: [...eventosHeroi, ...resposta.eventos],
  );
}

/// Atalho para executar o golpe neutro (índice 0) da criatura ativa.
ResultadoAcao atacar(EstadoCombate estado, Rng rng) => golpear(estado, 0, rng);

/// Troca a criatura ativa para [indiceCriatura], gastando o turno contra a ação do monstro.
ResultadoAcao trocar(EstadoCombate estado, int indiceCriatura, Rng rng) {
  if (estado.resultado != ResultadoCombate.emAndamento) {
    return ResultadoAcao(estado: estado);
  }
  final heroi = estado.heroi;
  if (indiceCriatura < 0 ||
      indiceCriatura >= heroi.equipe.length ||
      indiceCriatura == heroi.ativa ||
      heroi.equipe[indiceCriatura].desmaiada) {
    return ResultadoAcao(estado: estado);
  }

  final novoHeroi = heroi.copyWith(ativa: indiceCriatura);
  final nova = novoHeroi.criaturaAtiva;
  final evento = EventoCombate.troca(
    valor: indiceCriatura,
    descricao: '${nova.conteudo.nome} entrou em campo!',
  );

  final estadoAposTroca = estado.copyWith(
    heroi: novoHeroi,
    log: [...estado.log, evento],
  );
  final resposta = turnoMonstro(estadoAposTroca, rng, aposTroca: true);
  return ResultadoAcao(
    estado: resposta.estado,
    eventos: [evento, ...resposta.eventos],
  );
}

/// Calcula a probabilidade de domar [m] em `[0.0, Regras.chanceDomarMax]`.
///
/// Chefes nunca podem ser domados (retorna `0.0`).
double chanceDomar(Monstro m, {double bonus = 0}) {
  if (m.ehChefe) return 0.0;
  final fracaoPv = m.pvMax > 0 ? (m.pv / m.pvMax).clamp(0.0, 1.0) : 1.0;
  final atordoado = _buscarStatus(m.status, TipoStatus.atordoado) != null;
  final chance =
      Regras.chanceDomarBase +
      Regras.chanceDomarFerido * (1.0 - fracaoPv) +
      (atordoado ? Regras.bonusDomarAtordoado : 0.0) -
      (m.elite ? Regras.penalidadeDomarElite : 0.0) +
      bonus;
  return chance.clamp(0.0, Regras.chanceDomarMax);
}

/// Tenta domar o monstro atual gastando 1 isca.
///
/// Em sucesso, encerra o combate com vitória e adiciona a criatura à equipe
/// (ou a deixa em `EstadoCombate.domadaPendente` se a equipe estiver cheia).
/// Em falha, o monstro age em seguida.
ResultadoAcao domar(EstadoCombate e, Rng rng) {
  if (e.resultado != ResultadoCombate.emAndamento ||
      e.monstro.ehChefe ||
      e.heroi.iscas <= 0) {
    return ResultadoAcao(estado: e);
  }

  final heroiComIscaGasta = e.heroi.copyWith(iscas: e.heroi.iscas - 1);
  final chance = chanceDomar(e.monstro, bonus: e.heroi.bonusDomar);

  if (rng.chance(chance)) {
    final nivel = Regras.nivelDomado(e.andar) + (e.monstro.elite ? 1 : 0);
    final pvInicial = max(
      1,
      (Regras.pvCriatura(nivel) + heroiComIscaGasta.bonusPvEquipe) ~/ 2,
    );
    final novaCriatura = Criatura(
      conteudo: e.monstro.conteudo,
      nivel: nivel,
      pv: pvInicial,
    );
    final temVaga = heroiComIscaGasta.equipe.length < Regras.maxEquipe;
    final heroiAtualizado = temVaga
        ? heroiComIscaGasta.copyWith(
            equipe: [...heroiComIscaGasta.equipe, novaCriatura],
          )
        : heroiComIscaGasta;
    final evento = EventoCombate.domado(
      descricao: '${e.monstro.conteudo.nome} foi domado!',
    );
    return ResultadoAcao(
      estado: e.copyWith(
        heroi: heroiAtualizado,
        resultado: ResultadoCombate.vitoria,
        log: [...e.log, evento],
        domadaPendente: temVaga ? null : novaCriatura,
      ),
      eventos: [evento],
    );
  }

  final evento = EventoCombate.domarFalhou(
    descricao: '${e.monstro.conteudo.nome} resistiu à isca!',
  );
  final estadoAposFalha = e.copyWith(
    heroi: heroiComIscaGasta,
    log: [...e.log, evento],
  );
  final resposta = turnoMonstro(estadoAposFalha, rng);
  return ResultadoAcao(
    estado: resposta.estado,
    eventos: [evento, ...resposta.eventos],
  );
}

/// Aplica apenas a postura defensiva da criatura ativa (sem rodar o turno do monstro).
ResultadoAcao defender(EstadoCombate estado) {
  if (estado.resultado != ResultadoCombate.emAndamento) {
    return ResultadoAcao(estado: estado);
  }

  final novoPv = min(estado.heroi.pvMax, estado.heroi.pv + Regras.curaDefender);
  final curado = novoPv - estado.heroi.pv;
  var heroiAtualizado = estado.heroi.copyWith(pv: novoPv);
  if (heroiAtualizado.criaturaAtiva.recargaForte > 0) {
    heroiAtualizado = _atualizarAtiva(
      heroiAtualizado,
      (c) => c.copyWith(recargaForte: max(0, c.recargaForte - 1)),
    );
  }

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

/// Executa a ação completa de defender: postura da ativa seguida do turno do monstro.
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

/// Usa uma poção na criatura ativa (sem rodar o turno do monstro); ignora se não houver poções.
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

Monstro _aplicarRegeneracao(Monstro monstro, List<EventoCombate> eventos) {
  if (monstro.traco != Traco.regenera ||
      monstro.pv <= 0 ||
      monstro.pv >= monstro.pvMax) {
    return monstro;
  }
  final curaBruta = max(1, (monstro.pvMax * Regras.fracaoRegenera).round());
  final novoPv = min(monstro.pvMax, monstro.pv + curaBruta);
  final curado = novoPv - monstro.pv;
  if (curado <= 0) {
    return monstro;
  }
  eventos.add(
    EventoCombate.cura(
      curado,
      descricao: '${monstro.conteudo.nome} se remendou e recuperou $curado PV.',
      doMonstro: true,
    ),
  );
  return monstro.copyWith(pv: novoPv);
}

/// Resolve o turno do monstro: tick de queimando, atordoamento, ação da intenção e próxima intenção.
ResultadoAcao turnoMonstro(
  EstadoCombate estado,
  Rng rng, {
  bool aposTroca = false,
}) {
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

  // 2. Se atordoado, perde o turno, interrompe carga e sorteia a próxima intenção.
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
    monstroAtual = _aplicarRegeneracao(monstroAtual, eventos);

    final proximaIntencao = sortearIntencao(monstroAtual, heroiAtual, rng);
    final estadoPosPulo = estado.copyWith(
      monstro: monstroAtual,
      monstroCarregando: false,
      monstroDefendendo: false,
      intencao: proximaIntencao,
      turno: estado.turno + 1,
      log: [...estado.log, ...eventos],
    );
    return ResultadoAcao(estado: estadoPosPulo, eventos: eventos);
  }

  // 3. Executa a intenção atual (ou solta o golpe carregado no turno anterior).
  var monstroDefendendoProximo = false;
  var executouAtaque = false;

  if (!estado.monstroCarregando &&
      estado.intencao.tipo == TipoIntencao.carregar) {
    final posEnfraquecido = _decrementarStatus(
      monstroAtual.status,
      TipoStatus.enfraquecido,
    );
    if (posEnfraquecido.expirado != null) {
      eventos.add(posEnfraquecido.expirado!);
    }
    monstroAtual = monstroAtual.copyWith(status: posEnfraquecido.status);
    monstroAtual = _aplicarRegeneracao(monstroAtual, eventos);

    final valorCarregado = calcularValorPrevisto(
      TipoIntencao.carregar,
      monstroAtual,
      heroiAtual,
    );
    final intencaoCarregada = Intencao(
      tipo: TipoIntencao.carregar,
      valorPrevisto: valorCarregado,
      elemento: monstroAtual.elemento,
    );
    eventos.add(
      EventoCombate.intencao(
        valor: valorCarregado,
        descricao:
            '${monstroAtual.conteudo.nome} está carregando um golpe de ${monstroAtual.elemento.name}!',
      ),
    );
    final estadoCarregando = estado.copyWith(
      heroi: heroiAtual,
      monstro: monstroAtual,
      defendendo: false,
      monstroCarregando: true,
      monstroDefendendo: false,
      intencao: intencaoCarregada,
      turno: estado.turno + 1,
      log: [...estado.log, ...eventos],
    );
    return ResultadoAcao(estado: estadoCarregando, eventos: eventos);
  }

  if (!estado.monstroCarregando &&
      estado.intencao.tipo == TipoIntencao.defender) {
    monstroDefendendoProximo = true;
    eventos.add(
      EventoCombate.defesa(
        descricao: '${monstroAtual.conteudo.nome} assumiu postura defensiva.',
        doMonstro: true,
      ),
    );
  } else if (!estado.monstroCarregando &&
      estado.intencao.tipo == TipoIntencao.cura) {
    final curaBruta = (monstroAtual.pvMax * Regras.fracaoCuraMonstro).round();
    final novoPv = min(monstroAtual.pvMax, monstroAtual.pv + curaBruta);
    final curado = novoPv - monstroAtual.pv;
    monstroAtual = monstroAtual.copyWith(pv: novoPv);
    eventos.add(
      EventoCombate.cura(
        curado,
        descricao: '${monstroAtual.conteudo.nome} recuperou $curado de vida.',
        doMonstro: true,
      ),
    );
  } else {
    executouAtaque = true;
    final ehCarregado = estado.monstroCarregando;
    final furiosoAtivo = _estaFurioso(monstroAtual);
    final atqEfetivo = _atqEfetivoMonstro(monstroAtual);

    final poder = ehCarregado
        ? Regras.poderGolpeForte
        : Regras.poderGolpeNeutro;
    final elementoGolpe = ehCarregado ? monstroAtual.elemento : Elemento.nenhum;

    var danoBruto = calcularDanoGolpe(
      atq: atqEfetivo,
      poder: poder,
      d6: _rolarD6Monstro(monstroAtual, rng),
      def: heroiAtual.defEfetiva,
      elementoGolpe: elementoGolpe,
      elementoDefensor: heroiAtual.criaturaAtiva.elemento,
    );
    final oportunistaAtivo =
        aposTroca && monstroAtual.traco == Traco.oportunista;
    if (oportunistaAtivo) {
      danoBruto = max(
        Regras.danoMinimo,
        (danoBruto * Regras.multOportunista).round(),
      );
    }
    final danoAposDefesa = estado.defendendo
        ? danoBruto ~/ Regras.divisorDefender
        : danoBruto;

    final posEscudo = _absorverComEscudo(heroiAtual.status, danoAposDefesa);
    final danoNaVida = posEscudo.danoRestante;
    final novoPvHeroi = max(0, heroiAtual.pv - danoNaVida);

    heroiAtual = heroiAtual.copyWith(pv: novoPvHeroi, status: posEscudo.status);
    final String descricaoGolpe;
    if (oportunistaAtivo) {
      descricaoGolpe =
          '${monstroAtual.conteudo.nome} aproveitou a troca e causou $danoNaVida de dano!';
    } else if (furiosoAtivo && ehCarregado) {
      descricaoGolpe =
          '${monstroAtual.conteudo.nome} soltou golpe furioso de ${monstroAtual.elemento.name} e causou $danoNaVida de dano!';
    } else if (furiosoAtivo) {
      descricaoGolpe =
          '${monstroAtual.conteudo.nome} atacou em fúria e causou $danoNaVida de dano!';
    } else if (ehCarregado) {
      descricaoGolpe =
          '${monstroAtual.conteudo.nome} soltou golpe de ${monstroAtual.elemento.name} e causou $danoNaVida de dano!';
    } else {
      descricaoGolpe =
          '${monstroAtual.conteudo.nome} causou $danoNaVida de dano.';
    }
    eventos.add(
      EventoCombate.danoNoHeroi(
        danoNaVida,
        descricao: descricaoGolpe,
        doMonstro: true,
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
  }

  final posEnfraquecido = _decrementarStatus(
    monstroAtual.status,
    TipoStatus.enfraquecido,
  );
  if (posEnfraquecido.expirado != null) {
    eventos.add(posEnfraquecido.expirado!);
  }
  monstroAtual = monstroAtual.copyWith(status: posEnfraquecido.status);

  if (executouAtaque &&
      heroiAtual.pv <= 0 &&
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

  // Desmaio da criatura ativa: troca automática sem custo de turno ou derrota.
  if (executouAtaque && heroiAtual.pv <= 0) {
    final nomeCaida = heroiAtual.criaturaAtiva.conteudo.nome;
    eventos.add(EventoCombate.desmaio(descricao: '$nomeCaida desmaiou!'));
    final proxima = heroiAtual.proximaVivaIndex;
    if (proxima != null) {
      heroiAtual = heroiAtual.copyWith(ativa: proxima);
      eventos.add(
        EventoCombate.troca(
          valor: proxima,
          descricao:
              '${heroiAtual.criaturaAtiva.conteudo.nome} entrou em campo!',
        ),
      );
    } else {
      eventos.add(
        const EventoCombate.morteHeroi(
          descricao: 'Toda a equipe desmaiou. Você foi derrotado.',
        ),
      );
      final estadoDerrota = estado.copyWith(
        heroi: heroiAtual,
        monstro: monstroAtual,
        defendendo: false,
        monstroCarregando: false,
        monstroDefendendo: false,
        resultado: ResultadoCombate.derrota,
        log: [...estado.log, ...eventos],
      );
      return ResultadoAcao(estado: estadoDerrota, eventos: eventos);
    }
  }

  if (executouAtaque && heroiAtual.temEfeito(EfeitoItem.espinhos)) {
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
        monstroCarregando: false,
        monstroDefendendo: false,
        resultado: ResultadoCombate.vitoria,
        log: [...estado.log, ...eventos],
      );
      return ResultadoAcao(estado: estadoVitoria, eventos: eventos);
    }
    final posFase = verificarTrocaFaseChefe(monstroAtual);
    monstroAtual = posFase.monstro;
    eventos.addAll(posFase.eventos);
  }

  monstroAtual = _aplicarRegeneracao(monstroAtual, eventos);

  final proximaIntencao = sortearIntencao(monstroAtual, heroiAtual, rng);
  final proximoEstado = estado.copyWith(
    heroi: heroiAtual,
    monstro: monstroAtual,
    defendendo: false,
    monstroCarregando: false,
    monstroDefendendo: monstroDefendendoProximo,
    intencao: proximaIntencao,
    turno: estado.turno + 1,
    log: [...estado.log, ...eventos],
  );
  return ResultadoAcao(estado: proximoEstado, eventos: eventos);
}

Heroi _atualizarAtiva(Heroi heroi, Criatura Function(Criatura) transformar) {
  final novaEquipe = List<Criatura>.unmodifiable([
    for (var i = 0; i < heroi.equipe.length; i++)
      i == heroi.ativa ? transformar(heroi.equipe[i]) : heroi.equipe[i],
  ]);
  return heroi.copyWith(equipe: novaEquipe);
}

StatusAtivo _statusDoGolpe(TipoStatus tipo) {
  return switch (tipo) {
    TipoStatus.queimando => const StatusAtivo(
      tipo: TipoStatus.queimando,
      valor: Regras.danoItemQueimar,
      turnosRestantes: Regras.turnosQueimando,
    ),
    TipoStatus.atordoado => const StatusAtivo(
      tipo: TipoStatus.atordoado,
      turnosRestantes: Regras.turnosAtordoado,
    ),
    TipoStatus.enfraquecido => const StatusAtivo(
      tipo: TipoStatus.enfraquecido,
      turnosRestantes: Regras.turnosEnfraquecido,
    ),
    TipoStatus.escudo => const StatusAtivo(
      tipo: TipoStatus.escudo,
      valor: Regras.danoMinimo,
      turnosRestantes: 0,
    ),
  };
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
