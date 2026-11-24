import 'dart:math';

import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/status.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/game/tipos.dart';

/// Narração exibida quando o jogador tenta fugir da sala do chefe.
const String narracaoFugaBloqueada =
    'Não há escapatória! O chefe bloqueia a saída da sala.';

/// Retorna o multiplicador numérico correspondente à [potencia] do veredito.
double multiplicadorPotencia(Potencia potencia) {
  return switch (potencia) {
    Potencia.fraca => Regras.multPotenciaFraca,
    Potencia.media => Regras.multPotenciaMedia,
    Potencia.forte => Regras.multPotenciaForte,
  };
}

/// Calcula o valor numérico do feitiço para [andar], [potencia] e [critico].
int calcularValorFeitico({
  required int andar,
  required Potencia potencia,
  required bool critico,
}) {
  final andarEfetivo = andar.clamp(Regras.andarInicial, Regras.totalAndares);
  final poderBase = Regras.poderBaseFeitico(andarEfetivo);
  final mult = multiplicadorPotencia(potencia);
  final fatorCritico = critico ? Regras.multCriticoFeitico : 1.0;
  return (poderBase * mult * fatorCritico).round();
}

/// Retorna o maior valor possível de feitiço no [andar] informado.
int tetoFeitico(int andar) =>
    calcularValorFeitico(andar: andar, potencia: Potencia.forte, critico: true);

/// Calcula o bônus de ouro por criatividade (0 para notas ≤ 3, 8 para 4, 10 para 5).
int calcularOuroCriatividade(int criatividade) {
  final nota = criatividade.clamp(
    Regras.criatividadeMin,
    Regras.criatividadeMax,
  );
  return nota >= Regras.criatividadeMinOuro
      ? nota * Regras.multOuroCriatividade
      : 0;
}

/// Resultado completo da aplicação de um feitiço livre sobre um combate.
class ResultadoFeitico {
  /// Cria o resultado imutável de um feitiço aplicado em combate.
  ResultadoFeitico({
    required this.estado,
    required this.veredito,
    required this.efeitoAplicado,
    required this.valor,
    required this.critico,
    required this.ouroBonus,
    this.fugaBloqueada = false,
    this.statusAplicado,
    this.statusNoMonstro = true,
    List<EventoCombate> eventos = const [],
  }) : eventos = List<EventoCombate>.unmodifiable(eventos);

  /// Estado final do combate após o feitiço e eventual resposta do monstro.
  final EstadoCombate estado;

  /// Veredito qualitativo original recebido da fonte de conteúdo.
  final Veredito veredito;

  /// Efeito efetivamente aplicado (ex.: `fugir` contra chefe vira `nada`).
  final EfeitoFeitico efeitoAplicado;

  /// Valor calculado pela fórmula determinística do código.
  final int valor;

  /// Indica se houve acerto crítico elemental (elemento == fraqueza do monstro).
  final bool critico;

  /// Bônus de ouro concedido pela criatividade do feitiço.
  final int ouroBonus;

  /// Verdadeiro quando o feitiço tentou `fugir` contra o chefe e foi bloqueado.
  final bool fugaBloqueada;

  /// Status temporário aplicado pelo feitiço, quando houver.
  final StatusAtivo? statusAplicado;

  /// Indica se [statusAplicado] atingiu o monstro (`true`) ou o herói (`false`).
  final bool statusNoMonstro;

  /// Eventos produzidos durante a resolução do feitiço e do turno do monstro.
  final List<EventoCombate> eventos;

  /// Narração a ser exibida na UI, substituindo fugas bloqueadas contra chefe.
  String get narracaoExibicao =>
      fugaBloqueada ? narracaoFugaBloqueada : veredito.narracao;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResultadoFeitico &&
          runtimeType == other.runtimeType &&
          estado == other.estado &&
          veredito == other.veredito &&
          efeitoAplicado == other.efeitoAplicado &&
          valor == other.valor &&
          critico == other.critico &&
          ouroBonus == other.ouroBonus &&
          fugaBloqueada == other.fugaBloqueada &&
          statusAplicado == other.statusAplicado &&
          statusNoMonstro == other.statusNoMonstro &&
          _listasIguais(eventos, other.eventos);

  @override
  int get hashCode => Object.hash(
    estado,
    veredito,
    efeitoAplicado,
    valor,
    critico,
    ouroBonus,
    fugaBloqueada,
    statusAplicado,
    statusNoMonstro,
    Object.hashAll(eventos),
  );
}

/// Transforma um [veredito] em efeitos numéricos e estado atualizado de combate.
ResultadoFeitico aplicarFeitico(
  EstadoCombate estado,
  Veredito veredito,
  int andar, {
  Rng? rng,
}) {
  if (estado.resultado != ResultadoCombate.emAndamento ||
      estado.feiticosRestantes <= 0) {
    return ResultadoFeitico(
      estado: estado,
      veredito: veredito,
      efeitoAplicado: EfeitoFeitico.nada,
      valor: 0,
      critico: false,
      ouroBonus: 0,
    );
  }

  final rngEfetivo = rng ?? Rng(andar * 31 + estado.turno);
  final ouroBonus = calcularOuroCriatividade(veredito.criatividade);
  final fugaBloqueada =
      veredito.efeito == EfeitoFeitico.fugir && estado.monstro.ehChefe;
  final efeitoEfetivo = fugaBloqueada ? EfeitoFeitico.nada : veredito.efeito;
  final temValorOuAlvo =
      efeitoEfetivo != EfeitoFeitico.nada &&
      efeitoEfetivo != EfeitoFeitico.fugir;
  final critico =
      temValorOuAlvo &&
      veredito.elemento != Elemento.nenhum &&
      veredito.elemento == fraquezaDe(estado.monstro.elemento);
  final valor = temValorOuAlvo
      ? calcularValorFeitico(
          andar: andar,
          potencia: veredito.potencia,
          critico: critico,
        )
      : 0;

  var atual = estado.copyWith(feiticosRestantes: estado.feiticosRestantes - 1);
  final eventosFeitico = <EventoCombate>[];
  StatusAtivo? statusAplicado;
  var statusNoMonstro = true;

  switch (efeitoEfetivo) {
    case EfeitoFeitico.dano:
    case EfeitoFeitico.congelar:
      final dano = max(Regras.danoMinimo, valor);
      if (critico) {
        final descricaoCritico = efeitoEfetivo == EfeitoFeitico.congelar
            ? 'Crítico elemental! O gelo atingiu o ponto fraco.'
            : 'Crítico elemental! O feitiço causou $dano de dano.';
        eventosFeitico.add(
          EventoCombate.critico(valor: dano, descricao: descricaoCritico),
        );
      }

      final novoPv = max(0, atual.monstro.pv - dano);
      var monstroAtual = atual.monstro.copyWith(pv: novoPv);
      eventosFeitico.add(
        EventoCombate.danoNoMonstro(
          dano,
          descricao:
              'O feitiço causou $dano de dano em ${monstroAtual.conteudo.nome}.',
        ),
      );

      if (novoPv <= 0) {
        eventosFeitico.add(
          EventoCombate.morteMonstro(
            descricao: '${monstroAtual.conteudo.nome} foi derrotado.',
          ),
        );
        final estadoVitoria = atual.copyWith(
          monstro: monstroAtual,
          resultado: ResultadoCombate.vitoria,
          log: [...atual.log, ...eventosFeitico],
        );
        return ResultadoFeitico(
          estado: estadoVitoria,
          veredito: veredito,
          efeitoAplicado: efeitoEfetivo,
          valor: valor,
          critico: critico,
          ouroBonus: ouroBonus,
          fugaBloqueada: fugaBloqueada,
          eventos: eventosFeitico,
        );
      }

      final posFase = verificarTrocaFaseChefe(monstroAtual);
      monstroAtual = posFase.monstro;
      eventosFeitico.addAll(posFase.eventos);
      atual = atual.copyWith(
        monstro: monstroAtual,
        log: [...atual.log, ...eventosFeitico],
      );

      if (efeitoEfetivo == EfeitoFeitico.congelar) {
        statusAplicado = const StatusAtivo(
          tipo: TipoStatus.atordoado,
          turnosRestantes: Regras.turnosAtordoado,
        );
        final resStatus = aplicarStatus(
          atual,
          status: statusAplicado,
          noMonstro: true,
        );
        atual = resStatus.estado;
        eventosFeitico.addAll(resStatus.eventos);
      }

    case EfeitoFeitico.queimar:
      final danoPorTurno = max(
        Regras.danoMinimo,
        (valor + Regras.divisorQueimar - 1) ~/ Regras.divisorQueimar,
      );
      statusAplicado = StatusAtivo(
        tipo: TipoStatus.queimando,
        valor: danoPorTurno,
        turnosRestantes: Regras.turnosQueimando,
      );
      final aplicado = _aplicarStatusComCritico(
        atual,
        status: statusAplicado,
        noMonstro: true,
        critico: critico,
        valorCritico: valor,
        descricaoCritico: 'Crítico elemental! Chamas intensas envolvem o alvo.',
      );
      atual = aplicado.estado;
      eventosFeitico.addAll(aplicado.eventos);

    case EfeitoFeitico.cura:
      if (critico) {
        eventosFeitico.add(
          EventoCombate.critico(
            valor: valor,
            descricao: 'Crítico elemental! A magia de cura brilha mais forte.',
          ),
        );
      }
      final novoPv = min(atual.heroi.pvMax, atual.heroi.pv + valor);
      final curado = novoPv - atual.heroi.pv;
      eventosFeitico.add(
        EventoCombate.cura(
          curado,
          descricao: 'O feitiço recuperou $curado de vida.',
        ),
      );
      atual = atual.copyWith(
        heroi: atual.heroi.copyWith(pv: novoPv),
        log: [...atual.log, ...eventosFeitico],
      );

    case EfeitoFeitico.escudo:
      statusNoMonstro = false;
      statusAplicado = StatusAtivo(
        tipo: TipoStatus.escudo,
        valor: max(Regras.danoMinimo, valor),
        turnosRestantes: 0,
      );
      final aplicado = _aplicarStatusComCritico(
        atual,
        status: statusAplicado,
        noMonstro: false,
        critico: critico,
        valorCritico: valor,
        descricaoCritico: 'Crítico elemental! O escudo se fortalece.',
      );
      atual = aplicado.estado;
      eventosFeitico.addAll(aplicado.eventos);

    case EfeitoFeitico.atordoar:
      final turnos = veredito.potencia == Potencia.forte
          ? Regras.turnosAtordoadoForte
          : Regras.turnosAtordoado;
      statusAplicado = StatusAtivo(
        tipo: TipoStatus.atordoado,
        turnosRestantes: turnos,
      );
      final aplicado = _aplicarStatusComCritico(
        atual,
        status: statusAplicado,
        noMonstro: true,
        critico: critico,
        descricaoCritico: 'Crítico elemental! O golpe atordoa profundamente.',
      );
      atual = aplicado.estado;
      eventosFeitico.addAll(aplicado.eventos);

    case EfeitoFeitico.enfraquecer:
      statusAplicado = const StatusAtivo(
        tipo: TipoStatus.enfraquecido,
        turnosRestantes: Regras.turnosEnfraquecido,
      );
      final aplicado = _aplicarStatusComCritico(
        atual,
        status: statusAplicado,
        noMonstro: true,
        critico: critico,
        descricaoCritico:
            'Crítico elemental! O enfraquecimento atinge em cheio.',
      );
      atual = aplicado.estado;
      eventosFeitico.addAll(aplicado.eventos);

    case EfeitoFeitico.fugir:
      eventosFeitico.add(
        const EventoCombate.fuga(
          descricao: 'Você fugiu do combate sem levar espólios.',
        ),
      );
      final estadoFuga = atual.copyWith(
        resultado: ResultadoCombate.fuga,
        log: [...atual.log, ...eventosFeitico],
      );
      return ResultadoFeitico(
        estado: estadoFuga,
        veredito: veredito,
        efeitoAplicado: efeitoEfetivo,
        valor: valor,
        critico: critico,
        ouroBonus: ouroBonus,
        fugaBloqueada: fugaBloqueada,
        eventos: eventosFeitico,
      );

    case EfeitoFeitico.nada:
      break;
  }

  final resposta = turnoMonstro(atual, rngEfetivo);
  return ResultadoFeitico(
    estado: resposta.estado,
    veredito: veredito,
    efeitoAplicado: efeitoEfetivo,
    valor: valor,
    critico: critico,
    ouroBonus: ouroBonus,
    fugaBloqueada: fugaBloqueada,
    statusAplicado: statusAplicado,
    statusNoMonstro: statusNoMonstro,
    eventos: [...eventosFeitico, ...resposta.eventos],
  );
}

({EstadoCombate estado, List<EventoCombate> eventos}) _aplicarStatusComCritico(
  EstadoCombate estado, {
  required StatusAtivo status,
  required bool noMonstro,
  required bool critico,
  required String descricaoCritico,
  int? valorCritico,
}) {
  final eventos = <EventoCombate>[];
  var base = estado;
  if (critico) {
    final eventoCritico = EventoCombate.critico(
      valor: valorCritico,
      descricao: descricaoCritico,
    );
    eventos.add(eventoCritico);
    base = base.copyWith(log: [...base.log, eventoCritico]);
  }
  final resStatus = aplicarStatus(base, status: status, noMonstro: noMonstro);
  eventos.addAll(resStatus.eventos);
  return (estado: resStatus.estado, eventos: eventos);
}

bool _listasIguais<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
