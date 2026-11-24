import 'package:masmorra_viva/game/modelos/conteudo.dart';

const Object _ausente = Object();

/// Tipos de encontro possíveis nas salas do mapa.
enum TipoSala {
  combate,
  elite,
  evento,
  bau,
  fogueira,
  chefe;

  /// Indica se a sala usa conteúdo de monstro gerado para o andar.
  bool get temMonstro => this == combate || this == elite;
}

/// Nó imutável do mapa representando uma sala em determinado andar e coluna.
class Sala {
  /// Cria uma sala em [andar] e [coluna] com [tipo] e [ligacoes] para o próximo andar.
  const Sala({
    required this.andar,
    required this.coluna,
    required this.tipo,
    this.ligacoes = const [],
    this.monstro,
    this.evento,
    this.resolvida = false,
  });

  /// Reconstrói [Sala] a partir de JSON.
  factory Sala.fromJson(Map<String, dynamic> json) {
    return Sala(
      andar: (json['andar'] as num).toInt(),
      coluna: (json['coluna'] as num).toInt(),
      tipo: TipoSala.values.byName(json['tipo'] as String),
      ligacoes: List<int>.unmodifiable(
        (json['ligacoes'] as List<dynamic>).map((e) => (e as num).toInt()),
      ),
      monstro: json['monstro'] == null
          ? null
          : ConteudoMonstro.fromJson(
              Map<String, dynamic>.from(json['monstro'] as Map),
            ),
      evento: json['evento'] == null
          ? null
          : ConteudoEvento.fromJson(
              Map<String, dynamic>.from(json['evento'] as Map),
            ),
      resolvida: json['resolvida'] as bool? ?? false,
    );
  }

  /// Andar da sala (1 a 8).
  final int andar;

  /// Coluna da sala no andar (0 a 2).
  final int coluna;

  /// Tipo de sala (combate, evento, baú, fogueira ou chefe).
  final TipoSala tipo;

  /// Índices das colunas alcançáveis no andar seguinte (`andar + 1`).
  final List<int> ligacoes;

  /// Conteúdo de monstro pré-associado, quando aplicável.
  final ConteudoMonstro? monstro;

  /// Conteúdo de evento pré-associado, quando aplicável.
  final ConteudoEvento? evento;

  /// Indica se a sala já foi concluída nesta partida.
  final bool resolvida;

  /// Retorna uma cópia permitindo limpar [monstro] ou [evento] com `null`.
  Sala copyWith({
    int? andar,
    int? coluna,
    TipoSala? tipo,
    List<int>? ligacoes,
    Object? monstro = _ausente,
    Object? evento = _ausente,
    bool? resolvida,
  }) {
    return Sala(
      andar: andar ?? this.andar,
      coluna: coluna ?? this.coluna,
      tipo: tipo ?? this.tipo,
      ligacoes: ligacoes ?? this.ligacoes,
      monstro: identical(monstro, _ausente)
          ? this.monstro
          : monstro as ConteudoMonstro?,
      evento: identical(evento, _ausente)
          ? this.evento
          : evento as ConteudoEvento?,
      resolvida: resolvida ?? this.resolvida,
    );
  }

  /// Converte esta sala para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'andar': andar,
    'coluna': coluna,
    'tipo': tipo.name,
    'ligacoes': ligacoes,
    'monstro': monstro?.toJson(),
    'evento': evento?.toJson(),
    'resolvida': resolvida,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Sala &&
          runtimeType == other.runtimeType &&
          andar == other.andar &&
          coluna == other.coluna &&
          tipo == other.tipo &&
          _listasIguais(ligacoes, other.ligacoes) &&
          monstro == other.monstro &&
          evento == other.evento &&
          resolvida == other.resolvida;

  @override
  int get hashCode => Object.hash(
    andar,
    coluna,
    tipo,
    Object.hashAll(ligacoes),
    monstro,
    evento,
    resolvida,
  );
}

/// Estrutura completa de andares e salas gerados para uma partida.
class Mapa {
  /// Cria um mapa imutável a partir da lista de [salas].
  const Mapa({this.salas = const []});

  /// Reconstrói [Mapa] a partir de JSON.
  factory Mapa.fromJson(Map<String, dynamic> json) {
    return Mapa(
      salas: List<Sala>.unmodifiable(
        (json['salas'] as List<dynamic>).map(
          (e) => Sala.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      ),
    );
  }

  /// Todas as salas da masmorra.
  final List<Sala> salas;

  /// Busca a sala localizada exatamente em ([andar], [coluna]), ou `null`.
  Sala? salaEm(int andar, int coluna) {
    for (final sala in salas) {
      if (sala.andar == andar && sala.coluna == coluna) {
        return sala;
      }
    }
    return null;
  }

  /// Lista as salas pertencentes ao [andar] informado.
  List<Sala> salasDoAndar(int andar) =>
      salas.where((s) => s.andar == andar).toList();

  /// Retorna uma cópia com os campos informados alterados.
  Mapa copyWith({List<Sala>? salas}) {
    return Mapa(salas: salas ?? this.salas);
  }

  /// Converte este mapa para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'salas': [for (final s in salas) s.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Mapa &&
          runtimeType == other.runtimeType &&
          _listasIguais(salas, other.salas);

  @override
  int get hashCode => Object.hashAll(salas);
}

bool _listasIguais<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
