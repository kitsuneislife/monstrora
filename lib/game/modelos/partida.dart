import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';

const Object _ausente = Object();

/// Estado completo e serializável de uma partida em andamento ou finalizada.
class Partida {
  /// Cria uma partida imutável com semente, mapa, herói e progresso atual.
  const Partida({
    required this.semente,
    this.contadorRng = 0,
    required this.mapa,
    this.salaAtualAndar,
    this.salaAtualColuna,
    required this.heroi,
    this.ouroGanho = 0,
    this.feiticosMarcantes = const [],
    this.monstrosDerrotados = const [],
    this.feiticosRestantes = Regras.feiticosBase,
    this.chefe,
    this.terminada = false,
  });

  /// Reconstrói [Partida] a partir de JSON.
  factory Partida.fromJson(Map<String, dynamic> json) {
    return Partida(
      semente: (json['semente'] as num).toInt(),
      contadorRng: (json['contadorRng'] as num?)?.toInt() ?? 0,
      mapa: Mapa.fromJson(Map<String, dynamic>.from(json['mapa'] as Map)),
      salaAtualAndar: (json['salaAtualAndar'] as num?)?.toInt(),
      salaAtualColuna: (json['salaAtualColuna'] as num?)?.toInt(),
      heroi: Heroi.fromJson(Map<String, dynamic>.from(json['heroi'] as Map)),
      ouroGanho: (json['ouroGanho'] as num?)?.toInt() ?? 0,
      feiticosMarcantes: List<String>.unmodifiable(
        (json['feiticosMarcantes'] as List<dynamic>? ?? const []).map(
          (e) => e as String,
        ),
      ),
      monstrosDerrotados: List<String>.unmodifiable(
        (json['monstrosDerrotados'] as List<dynamic>? ?? const []).map(
          (e) => e as String,
        ),
      ),
      feiticosRestantes:
          (json['feiticosRestantes'] as num?)?.toInt() ?? Regras.feiticosBase,
      chefe: json['chefe'] == null
          ? null
          : ConteudoChefe.fromJson(
              Map<String, dynamic>.from(json['chefe'] as Map),
            ),
      terminada: json['terminada'] as bool? ?? false,
    );
  }

  /// Semente determinística desta partida.
  final int semente;

  /// Quantidade de avanços já consumidos no `Rng` da partida.
  final int contadorRng;

  /// Mapa de salas desta masmorra.
  final Mapa mapa;

  /// Andar da sala em que o herói se encontra, ou `null` antes da escolha inicial.
  final int? salaAtualAndar;

  /// Coluna da sala em que o herói se encontra, ou `null` antes da escolha inicial.
  final int? salaAtualColuna;

  /// Estado atual do herói na partida.
  final Heroi heroi;

  /// Ouro acumulado durante esta partida.
  final int ouroGanho;

  /// Frases/descrições de feitiços de destaque conjurados nesta partida.
  final List<String> feiticosMarcantes;

  /// Nomes dos monstros derrotados nesta partida (para contexto de boss e resumo).
  final List<String> monstrosDerrotados;

  /// Cargas de Feitiço Livre disponíveis para o combate atual.
  final int feiticosRestantes;

  /// Conteúdo pré-gerado do chefe final, quando já disponível.
  final ConteudoChefe? chefe;

  /// Indica se a partida foi encerrada (vitória ou derrota).
  final bool terminada;

  /// Sala correspondente a ([salaAtualAndar], [salaAtualColuna]), ou `null`.
  Sala? get salaAtual {
    if (salaAtualAndar == null || salaAtualColuna == null) {
      return null;
    }
    return mapa.salaEm(salaAtualAndar!, salaAtualColuna!);
  }

  /// Retorna uma cópia permitindo limpar campos anuláveis com `null`.
  Partida copyWith({
    int? semente,
    int? contadorRng,
    Mapa? mapa,
    Object? salaAtualAndar = _ausente,
    Object? salaAtualColuna = _ausente,
    Heroi? heroi,
    int? ouroGanho,
    List<String>? feiticosMarcantes,
    List<String>? monstrosDerrotados,
    int? feiticosRestantes,
    Object? chefe = _ausente,
    bool? terminada,
  }) {
    return Partida(
      semente: semente ?? this.semente,
      contadorRng: contadorRng ?? this.contadorRng,
      mapa: mapa ?? this.mapa,
      salaAtualAndar: identical(salaAtualAndar, _ausente)
          ? this.salaAtualAndar
          : salaAtualAndar as int?,
      salaAtualColuna: identical(salaAtualColuna, _ausente)
          ? this.salaAtualColuna
          : salaAtualColuna as int?,
      heroi: heroi ?? this.heroi,
      ouroGanho: ouroGanho ?? this.ouroGanho,
      feiticosMarcantes: feiticosMarcantes ?? this.feiticosMarcantes,
      monstrosDerrotados: monstrosDerrotados ?? this.monstrosDerrotados,
      feiticosRestantes: feiticosRestantes ?? this.feiticosRestantes,
      chefe: identical(chefe, _ausente) ? this.chefe : chefe as ConteudoChefe?,
      terminada: terminada ?? this.terminada,
    );
  }

  /// Converte esta partida para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'semente': semente,
    'contadorRng': contadorRng,
    'mapa': mapa.toJson(),
    'salaAtualAndar': salaAtualAndar,
    'salaAtualColuna': salaAtualColuna,
    'heroi': heroi.toJson(),
    'ouroGanho': ouroGanho,
    'feiticosMarcantes': feiticosMarcantes,
    'monstrosDerrotados': monstrosDerrotados,
    'feiticosRestantes': feiticosRestantes,
    'chefe': chefe?.toJson(),
    'terminada': terminada,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Partida &&
          runtimeType == other.runtimeType &&
          semente == other.semente &&
          contadorRng == other.contadorRng &&
          mapa == other.mapa &&
          salaAtualAndar == other.salaAtualAndar &&
          salaAtualColuna == other.salaAtualColuna &&
          heroi == other.heroi &&
          ouroGanho == other.ouroGanho &&
          _listasIguais(feiticosMarcantes, other.feiticosMarcantes) &&
          _listasIguais(monstrosDerrotados, other.monstrosDerrotados) &&
          feiticosRestantes == other.feiticosRestantes &&
          chefe == other.chefe &&
          terminada == other.terminada;

  @override
  int get hashCode => Object.hash(
    semente,
    contadorRng,
    mapa,
    salaAtualAndar,
    salaAtualColuna,
    heroi,
    ouroGanho,
    Object.hashAll(feiticosMarcantes),
    Object.hashAll(monstrosDerrotados),
    feiticosRestantes,
    chefe,
    terminada,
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
