import 'dart:math';

import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/status.dart';
import 'package:masmorra_viva/game/regras.dart';

const Object _ausente = Object();

/// Conjunto de relíquias equipadas pelo domador em seus três slots.
class Equipamento {
  /// Cria um conjunto de equipamento com slots opcionais.
  const Equipamento({this.arma, this.armadura, this.amuleto});

  /// Reconstrói [Equipamento] a partir de JSON.
  factory Equipamento.fromJson(Map<String, dynamic> json) {
    return Equipamento(
      arma: json['arma'] == null
          ? null
          : Item.fromJson(Map<String, dynamic>.from(json['arma'] as Map)),
      armadura: json['armadura'] == null
          ? null
          : Item.fromJson(Map<String, dynamic>.from(json['armadura'] as Map)),
      amuleto: json['amuleto'] == null
          ? null
          : Item.fromJson(Map<String, dynamic>.from(json['amuleto'] as Map)),
    );
  }

  /// Arma equipada, que soma bônus ao ATQ de toda a equipe.
  final Item? arma;

  /// Armadura equipada, que soma bônus à DEF de toda a equipe.
  final Item? armadura;

  /// Amuleto equipado, que multiplica bônus ao PV máximo de toda a equipe.
  final Item? amuleto;

  /// Retorna uma cópia permitindo limpar qualquer slot passando `null`.
  Equipamento copyWith({
    Object? arma = _ausente,
    Object? armadura = _ausente,
    Object? amuleto = _ausente,
  }) {
    return Equipamento(
      arma: identical(arma, _ausente) ? this.arma : arma as Item?,
      armadura: identical(armadura, _ausente)
          ? this.armadura
          : armadura as Item?,
      amuleto: identical(amuleto, _ausente) ? this.amuleto : amuleto as Item?,
    );
  }

  /// Converte este equipamento para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'arma': arma?.toJson(),
    'armadura': armadura?.toJson(),
    'amuleto': amuleto?.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Equipamento &&
          runtimeType == other.runtimeType &&
          arma == other.arma &&
          armadura == other.armadura &&
          amuleto == other.amuleto;

  @override
  int get hashCode => Object.hash(arma, armadura, amuleto);
}

/// Estado imutável do domador e sua equipe durante uma partida.
class Heroi {
  /// Cria um domador com [equipe] (1 a 3 criaturas), relíquias, bônus da Taverna e status.
  const Heroi({
    this.equipe = const [criaturaInicialFogo],
    this.ativa = 0,
    this.iscas = Regras.iscasIniciais,
    this.bonusPv = 0,
    this.bonusAtq = 0,
    this.bonusDef = 0,
    this.bonusCuraFogueira = 0,
    this.reducaoRecarga = 0,
    this.bonusDomar = 0,
    this.equipamento = const Equipamento(),
    this.pocoes = Regras.pocoesIniciais,
    this.mochila = const [],
    this.status = const [],
    this.maldicaoAtq = 0,
    this.maldicaoDef = 0,
    this.segundaChanceUsada = false,
  }) : assert(ativa >= 0, 'Índice da criatura ativa não pode ser negativo.');

  /// Cria o domador com a criatura inicial padrão de fogo e valores base de [Regras].
  const Heroi.inicial() : this();

  /// Reconstrói [Heroi] a partir de JSON; falha com [FormatException] em saves antigos sem `equipe`.
  factory Heroi.fromJson(Map<String, dynamic> json) {
    final rawEquipe = json['equipe'];
    if (rawEquipe is! List || rawEquipe.isEmpty) {
      throw const FormatException('Formato antigo sem equipe de criaturas.');
    }
    if (rawEquipe.length > Regras.maxEquipe) {
      throw const FormatException('Equipe excede o limite permitido.');
    }
    final equipe = List<Criatura>.unmodifiable(
      rawEquipe.map(
        (e) => Criatura.fromJson(Map<String, dynamic>.from(e as Map)),
      ),
    );
    final ativa = (json['ativa'] as num?)?.toInt() ?? 0;
    if (ativa < 0 || ativa >= equipe.length) {
      throw const FormatException('Índice de criatura ativa inválido.');
    }
    return Heroi(
      equipe: equipe,
      ativa: ativa,
      iscas: (json['iscas'] as num?)?.toInt() ?? Regras.iscasIniciais,
      bonusPv: (json['bonusPv'] as num?)?.toInt() ?? 0,
      bonusAtq: (json['bonusAtq'] as num?)?.toInt() ?? 0,
      bonusDef: (json['bonusDef'] as num?)?.toInt() ?? 0,
      bonusCuraFogueira: (json['bonusCuraFogueira'] as num?)?.toDouble() ?? 0,
      reducaoRecarga: (json['reducaoRecarga'] as num?)?.toInt() ?? 0,
      bonusDomar: (json['bonusDomar'] as num?)?.toDouble() ?? 0,
      equipamento: Equipamento.fromJson(
        Map<String, dynamic>.from(json['equipamento'] as Map),
      ),
      pocoes: (json['pocoes'] as num).toInt(),
      mochila: List<Item>.unmodifiable(
        (json['mochila'] as List<dynamic>).map(
          (e) => Item.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      ),
      status: List<StatusAtivo>.unmodifiable(
        (json['status'] as List<dynamic>).map(
          (e) => StatusAtivo.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      ),
      maldicaoAtq: (json['maldicaoAtq'] as num?)?.toInt() ?? 0,
      maldicaoDef: (json['maldicaoDef'] as num?)?.toInt() ?? 0,
      segundaChanceUsada: json['segundaChanceUsada'] as bool? ?? false,
    );
  }

  /// Criaturas na equipe do domador (entre 1 e [Regras.maxEquipe]).
  final List<Criatura> equipe;

  /// Índice da criatura atualmente em campo em [equipe].
  final int ativa;

  /// Quantidade de iscas carregadas pelo domador.
  final int iscas;

  /// Bônus de PV máximo vindo da Taverna, aplicado a toda a equipe.
  final int bonusPv;

  /// Bônus de ATQ vindo da Taverna, aplicado a toda a equipe.
  final int bonusAtq;

  /// Bônus de DEF vindo da Taverna, aplicado a toda a equipe.
  final int bonusDef;

  /// Bônus fracionário de cura em fogueiras vindo da Taverna.
  final double bonusCuraFogueira;

  /// Redução de turnos na recarga do golpe forte vinda da Taverna.
  final int reducaoRecarga;

  /// Bônus aditivo na chance de domar vindo da Taverna.
  final double bonusDomar;

  /// Relíquias atualmente equipadas nos slots do domador.
  final Equipamento equipamento;

  /// Quantidade de poções carregadas.
  final int pocoes;

  /// Itens guardados na mochila.
  final List<Item> mochila;

  /// Status temporários ativos no lado do jogador.
  final List<StatusAtivo> status;

  /// Penalidade acumulada de ATQ causada por maldições.
  final int maldicaoAtq;

  /// Penalidade acumulada de DEF causada por maldições.
  final int maldicaoDef;

  /// Indica se o efeito Segunda Chance já foi ativado nesta partida.
  final bool segundaChanceUsada;

  /// Criatura atualmente em campo.
  Criatura get criaturaAtiva => equipe[ativa];

  /// Bônus total de PV máximo (Taverna + amuleto) aplicado a cada criatura.
  int get bonusPvEquipe =>
      bonusPv + (equipamento.amuleto?.bonus ?? 0) * Regras.multiplicadorAmuleto;

  /// PV máximo efetivo de uma [criatura] considerando bônus da Taverna e amuleto.
  int pvMaxDe(Criatura criatura) => criatura.pvMax + bonusPvEquipe;

  /// Pontos de vida atuais da criatura ativa.
  int get pv => criaturaAtiva.pv;

  /// PV máximo efetivo da criatura ativa.
  int get pvMax => pvMaxDe(criaturaAtiva);

  /// Ataque efetivo da criatura ativa somando Taverna e arma, limitado a [Regras.atqMinimo].
  int get atqEfetivo => max(
    Regras.atqMinimo,
    criaturaAtiva.atq + bonusAtq + (equipamento.arma?.bonus ?? 0) - maldicaoAtq,
  );

  /// Defesa efetiva da criatura ativa somando Taverna e armadura, limitada a [Regras.defMinimo].
  int get defEfetiva => max(
    Regras.defMinimo,
    criaturaAtiva.def +
        bonusDef +
        (equipamento.armadura?.bonus ?? 0) -
        maldicaoDef,
  );

  /// Verdadeiro quando todas as criaturas da equipe estão desmaiadas.
  bool get todaEquipeDesmaiada => equipe.every((c) => c.desmaiada);

  /// Índice da primeira criatura viva diferente de [ativa], ou `null` se não houver.
  int? get proximaVivaIndex {
    for (var i = 0; i < equipe.length; i++) {
      if (i != ativa && equipe[i].viva) {
        return i;
      }
    }
    return null;
  }

  /// Aplica XP de vitória no [andar]: 100% para a ativa viva, 50% para as demais vivas.
  Heroi aplicarXpVitoria(int andar, {double multiplicador = 1.0}) {
    final xpCheio = (Regras.xpVitoria(andar) * multiplicador).round();
    final xpBanco = xpCheio ~/ Regras.divisorXpBanco;
    final bonus = bonusPvEquipe;
    final novaEquipe = List<Criatura>.unmodifiable([
      for (var i = 0; i < equipe.length; i++)
        equipe[i].viva
            ? equipe[i].ganharXp(
                i == ativa ? xpCheio : xpBanco,
                bonusPvMax: bonus,
              )
            : equipe[i],
    ]);
    return copyWith(equipe: novaEquipe);
  }

  /// Verifica se algum dos itens equipados possui o [efeito] especial informado.
  bool temEfeito(EfeitoItem efeito) {
    if (efeito == EfeitoItem.nenhum) return false;
    return equipamento.arma?.efeitoEspecial == efeito ||
        equipamento.armadura?.efeitoEspecial == efeito ||
        equipamento.amuleto?.efeitoEspecial == efeito;
  }

  /// Soma o valor total de escudos ativos em [status].
  int get escudoAtual {
    var total = 0;
    for (final ativo in status) {
      if (ativo.tipo == TipoStatus.escudo) {
        total += ativo.valor;
      }
    }
    return total;
  }

  /// Retorna uma cópia com os campos informados alterados.
  ///
  /// Passar [pv] atualiza diretamente os pontos de vida da criatura ativa.
  Heroi copyWith({
    List<Criatura>? equipe,
    int? ativa,
    int? iscas,
    int? bonusPv,
    int? bonusAtq,
    int? bonusDef,
    double? bonusCuraFogueira,
    int? reducaoRecarga,
    double? bonusDomar,
    int? pv,
    Equipamento? equipamento,
    int? pocoes,
    List<Item>? mochila,
    List<StatusAtivo>? status,
    int? maldicaoAtq,
    int? maldicaoDef,
    bool? segundaChanceUsada,
  }) {
    final novaAtiva = ativa ?? this.ativa;
    var novaEquipe = equipe ?? this.equipe;
    if (pv != null) {
      novaEquipe = List<Criatura>.unmodifiable([
        for (var i = 0; i < novaEquipe.length; i++)
          i == novaAtiva ? novaEquipe[i].copyWith(pv: pv) : novaEquipe[i],
      ]);
    }
    return Heroi(
      equipe: novaEquipe,
      ativa: novaAtiva,
      iscas: iscas ?? this.iscas,
      bonusPv: bonusPv ?? this.bonusPv,
      bonusAtq: bonusAtq ?? this.bonusAtq,
      bonusDef: bonusDef ?? this.bonusDef,
      bonusCuraFogueira: bonusCuraFogueira ?? this.bonusCuraFogueira,
      reducaoRecarga: reducaoRecarga ?? this.reducaoRecarga,
      bonusDomar: bonusDomar ?? this.bonusDomar,
      equipamento: equipamento ?? this.equipamento,
      pocoes: pocoes ?? this.pocoes,
      mochila: mochila ?? this.mochila,
      status: status ?? this.status,
      maldicaoAtq: maldicaoAtq ?? this.maldicaoAtq,
      maldicaoDef: maldicaoDef ?? this.maldicaoDef,
      segundaChanceUsada: segundaChanceUsada ?? this.segundaChanceUsada,
    );
  }

  /// Converte este domador para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'equipe': [for (final c in equipe) c.toJson()],
    'ativa': ativa,
    'iscas': iscas,
    'bonusPv': bonusPv,
    'bonusAtq': bonusAtq,
    'bonusDef': bonusDef,
    'bonusCuraFogueira': bonusCuraFogueira,
    'reducaoRecarga': reducaoRecarga,
    'bonusDomar': bonusDomar,
    'equipamento': equipamento.toJson(),
    'pocoes': pocoes,
    'mochila': [for (final item in mochila) item.toJson()],
    'status': [for (final s in status) s.toJson()],
    'maldicaoAtq': maldicaoAtq,
    'maldicaoDef': maldicaoDef,
    'segundaChanceUsada': segundaChanceUsada,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Heroi &&
          runtimeType == other.runtimeType &&
          _listasIguais(equipe, other.equipe) &&
          ativa == other.ativa &&
          iscas == other.iscas &&
          bonusPv == other.bonusPv &&
          bonusAtq == other.bonusAtq &&
          bonusDef == other.bonusDef &&
          bonusCuraFogueira == other.bonusCuraFogueira &&
          reducaoRecarga == other.reducaoRecarga &&
          bonusDomar == other.bonusDomar &&
          equipamento == other.equipamento &&
          pocoes == other.pocoes &&
          _listasIguais(mochila, other.mochila) &&
          _listasIguais(status, other.status) &&
          maldicaoAtq == other.maldicaoAtq &&
          maldicaoDef == other.maldicaoDef &&
          segundaChanceUsada == other.segundaChanceUsada;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(equipe),
    ativa,
    iscas,
    bonusPv,
    bonusAtq,
    bonusDef,
    bonusCuraFogueira,
    reducaoRecarga,
    bonusDomar,
    equipamento,
    pocoes,
    Object.hashAll(mochila),
    Object.hashAll(status),
    maldicaoAtq,
    maldicaoDef,
    segundaChanceUsada,
  );
}

bool _listasIguais<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
