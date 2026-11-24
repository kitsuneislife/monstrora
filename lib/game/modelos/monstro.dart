import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/status.dart';
import 'package:masmorra_viva/game/regras.dart';

const Object _ausente = Object();

/// Traço estratégico opcional que altera a melhor resposta contra o monstro.
enum Traco { blindado, espinhoso, regenera, furioso, oportunista }

/// Estado imutável de um monstro ou chefe em combate.
class Monstro {
  /// Cria uma instância de monstro em combate.
  const Monstro({
    required this.conteudo,
    required this.pv,
    required this.pvMax,
    required this.atq,
    required this.def,
    this.elementoAtual,
    this.status = const [],
    this.ehChefe = false,
    this.fase = Regras.faseInicial,
    this.falasChefe = const [],
    this.traco,
    this.elite = false,
  });

  /// Reconstrói [Monstro] a partir de JSON.
  factory Monstro.fromJson(Map<String, dynamic> json) {
    final conteudo = ConteudoMonstro.fromJson(
      Map<String, dynamic>.from(json['conteudo'] as Map),
    );
    return Monstro(
      conteudo: conteudo,
      pv: (json['pv'] as num).toInt(),
      pvMax: (json['pvMax'] as num).toInt(),
      atq: (json['atq'] as num).toInt(),
      def: (json['def'] as num).toInt(),
      elementoAtual: json['elemento'] == null
          ? conteudo.elemento
          : Elemento.values.byName(json['elemento'] as String),
      status: List<StatusAtivo>.unmodifiable(
        (json['status'] as List<dynamic>).map(
          (e) => StatusAtivo.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      ),
      ehChefe: json['ehChefe'] as bool? ?? false,
      fase: (json['fase'] as num?)?.toInt() ?? Regras.faseInicial,
      falasChefe: List<String>.unmodifiable(
        (json['falasChefe'] as List<dynamic>? ?? const []).map(
          (e) => e as String,
        ),
      ),
      traco: json['traco'] == null
          ? null
          : Traco.values.byName(json['traco'] as String),
      elite: json['elite'] as bool? ?? false,
    );
  }

  /// Dados narrativos, visuais e elementais do monstro.
  final ConteudoMonstro conteudo;

  /// Pontos de vida atuais.
  final int pv;

  /// Pontos de vida máximos no combate.
  final int pvMax;

  /// Ataque atual (pode crescer com fases de chefe).
  final int atq;

  /// Defesa atual.
  final int def;

  /// Sobrescrita do elemento atual (quando diferente de `conteudo.elemento`).
  final Elemento? elementoAtual;

  /// Elemento atual em combate (no chefe muda a cada fase).
  Elemento get elemento => elementoAtual ?? conteudo.elemento;

  /// Status temporários ativos no monstro.
  final List<StatusAtivo> status;

  /// Indica se este inimigo é o chefe final da masmorra.
  final bool ehChefe;

  /// Fase atual do combate (relevante para o chefe: 1, 2 ou 3).
  final int fase;

  /// Falas associadas às fases do chefe.
  final List<String> falasChefe;

  /// Traço estratégico opcional do monstro.
  final Traco? traco;

  /// Indica se este inimigo é um monstro de elite.
  final bool elite;

  /// Retorna uma cópia com os campos informados alterados.
  Monstro copyWith({
    ConteudoMonstro? conteudo,
    int? pv,
    int? pvMax,
    int? atq,
    int? def,
    Elemento? elemento,
    List<StatusAtivo>? status,
    bool? ehChefe,
    int? fase,
    List<String>? falasChefe,
    Object? traco = _ausente,
    bool? elite,
  }) {
    return Monstro(
      conteudo: conteudo ?? this.conteudo,
      pv: pv ?? this.pv,
      pvMax: pvMax ?? this.pvMax,
      atq: atq ?? this.atq,
      def: def ?? this.def,
      elementoAtual: elemento ?? this.elemento,
      status: status ?? this.status,
      ehChefe: ehChefe ?? this.ehChefe,
      fase: fase ?? this.fase,
      falasChefe: falasChefe ?? this.falasChefe,
      traco: identical(traco, _ausente) ? this.traco : traco as Traco?,
      elite: elite ?? this.elite,
    );
  }

  /// Converte este monstro para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'conteudo': conteudo.toJson(),
    'pv': pv,
    'pvMax': pvMax,
    'atq': atq,
    'def': def,
    'elemento': elemento.name,
    'status': [for (final s in status) s.toJson()],
    'ehChefe': ehChefe,
    'fase': fase,
    'falasChefe': falasChefe,
    'traco': traco?.name,
    'elite': elite,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Monstro &&
          runtimeType == other.runtimeType &&
          conteudo == other.conteudo &&
          pv == other.pv &&
          pvMax == other.pvMax &&
          atq == other.atq &&
          def == other.def &&
          elemento == other.elemento &&
          _listasIguais(status, other.status) &&
          ehChefe == other.ehChefe &&
          fase == other.fase &&
          _listasIguais(falasChefe, other.falasChefe) &&
          traco == other.traco &&
          elite == other.elite;

  @override
  int get hashCode => Object.hash(
    conteudo,
    pv,
    pvMax,
    atq,
    def,
    elemento,
    Object.hashAll(status),
    ehChefe,
    fase,
    Object.hashAll(falasChefe),
    traco,
    elite,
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
