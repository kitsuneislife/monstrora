import 'dart:math';

import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/status.dart';
import 'package:masmorra_viva/game/regras.dart';

const Object _ausente = Object();

/// Conjunto de itens equipados pelo herói em seus três slots.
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

  /// Arma equipada, que soma bônus ao ATQ.
  final Item? arma;

  /// Armadura equipada, que soma bônus à DEF.
  final Item? armadura;

  /// Amuleto equipado, que multiplica bônus ao PV máximo.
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

/// Estado imutável do herói durante uma partida.
class Heroi {
  /// Cria um herói com atributos base (incluindo Taverna), equipamentos e status.
  const Heroi({
    this.pvBase = Regras.pvInicial,
    this.atqBase = Regras.atqInicial,
    this.defBase = Regras.defInicial,
    required this.pv,
    this.equipamento = const Equipamento(),
    this.pocoes = Regras.pocoesIniciais,
    this.mochila = const [],
    this.status = const [],
    this.maldicaoAtq = 0,
    this.maldicaoDef = 0,
    this.segundaChanceUsada = false,
  });

  /// Cria o herói com os valores iniciais padrão de [Regras].
  const Heroi.inicial() : this(pv: Regras.pvInicial);

  /// Reconstrói [Heroi] a partir de JSON.
  factory Heroi.fromJson(Map<String, dynamic> json) {
    return Heroi(
      pvBase: (json['pvBase'] as num).toInt(),
      atqBase: (json['atqBase'] as num).toInt(),
      defBase: (json['defBase'] as num).toInt(),
      pv: (json['pv'] as num).toInt(),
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

  /// PV máximo base (inicial + bônus da Taverna, antes do amuleto).
  final int pvBase;

  /// Ataque base (inicial + bônus da Taverna, antes de arma e maldições).
  final int atqBase;

  /// Defesa base (inicial + bônus da Taverna, antes de armadura e maldições).
  final int defBase;

  /// Pontos de vida atuais do herói.
  final int pv;

  /// Itens atualmente equipados nos slots do herói.
  final Equipamento equipamento;

  /// Quantidade de poções carregadas.
  final int pocoes;

  /// Itens guardados na mochila.
  final List<Item> mochila;

  /// Status temporários ativos no herói.
  final List<StatusAtivo> status;

  /// Penalidade acumulada de ATQ causada por maldições.
  final int maldicaoAtq;

  /// Penalidade acumulada de DEF causada por maldições.
  final int maldicaoDef;

  /// Indica se o efeito Segunda Chance já foi ativado nesta partida.
  final bool segundaChanceUsada;

  /// PV máximo efetivo considerando o multiplicador do amuleto equipado.
  int get pvMax =>
      pvBase + (equipamento.amuleto?.bonus ?? 0) * Regras.multiplicadorAmuleto;

  /// Ataque efetivo somando arma e descontando maldições, limitado a [Regras.atqMinimo].
  int get atqEfetivo => max(
    Regras.atqMinimo,
    atqBase + (equipamento.arma?.bonus ?? 0) - maldicaoAtq,
  );

  /// Defesa efetiva somando armadura e descontando maldições, limitada a [Regras.defMinimo].
  int get defEfetiva => max(
    Regras.defMinimo,
    defBase + (equipamento.armadura?.bonus ?? 0) - maldicaoDef,
  );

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
  Heroi copyWith({
    int? pvBase,
    int? atqBase,
    int? defBase,
    int? pv,
    Equipamento? equipamento,
    int? pocoes,
    List<Item>? mochila,
    List<StatusAtivo>? status,
    int? maldicaoAtq,
    int? maldicaoDef,
    bool? segundaChanceUsada,
  }) {
    return Heroi(
      pvBase: pvBase ?? this.pvBase,
      atqBase: atqBase ?? this.atqBase,
      defBase: defBase ?? this.defBase,
      pv: pv ?? this.pv,
      equipamento: equipamento ?? this.equipamento,
      pocoes: pocoes ?? this.pocoes,
      mochila: mochila ?? this.mochila,
      status: status ?? this.status,
      maldicaoAtq: maldicaoAtq ?? this.maldicaoAtq,
      maldicaoDef: maldicaoDef ?? this.maldicaoDef,
      segundaChanceUsada: segundaChanceUsada ?? this.segundaChanceUsada,
    );
  }

  /// Converte este herói para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'pvBase': pvBase,
    'atqBase': atqBase,
    'defBase': defBase,
    'pv': pv,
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
          pvBase == other.pvBase &&
          atqBase == other.atqBase &&
          defBase == other.defBase &&
          pv == other.pv &&
          equipamento == other.equipamento &&
          pocoes == other.pocoes &&
          _listasIguais(mochila, other.mochila) &&
          _listasIguais(status, other.status) &&
          maldicaoAtq == other.maldicaoAtq &&
          maldicaoDef == other.maldicaoDef &&
          segundaChanceUsada == other.segundaChanceUsada;

  @override
  int get hashCode => Object.hash(
    pvBase,
    atqBase,
    defBase,
    pv,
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
