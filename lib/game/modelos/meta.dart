import 'package:masmorra_viva/game/modelos/item.dart';

const Object _ausente = Object();

/// Ramos da árvore de melhorias da Taverna.
enum RamoMelhoria { vigor, garra, domador }

/// Melhorias permanentes adquiríveis na Taverna entre partidas.
enum Melhoria {
  coracaoDePedra,
  bracoForte,
  peleGrossa,
  segundaFaisca,
  mochilaVelha,
  bolsaDeIscas,
  brasaAcolhedora,
  instintoSelvagem,
  lacoFirme,
}

Melhoria? _melhoriaPorNome(String nome) {
  for (final valor in Melhoria.values) {
    if (valor.name == nome) return valor;
  }
  return null;
}

/// Registro no Codex de um item lendário descoberto pelo jogador.
class EntradaCodex {
  /// Cria uma entrada imutável do Codex.
  const EntradaCodex({
    required this.id,
    required this.nome,
    required this.descricao,
    required this.efeito,
    required this.icone,
    required this.dataIso,
  });

  /// Reconstrói [EntradaCodex] a partir de JSON.
  factory EntradaCodex.fromJson(Map<String, dynamic> json) {
    return EntradaCodex(
      id: json['id'] as String,
      nome: json['nome'] as String,
      descricao: json['descricao'] as String,
      efeito: EfeitoItem.values.byName(json['efeito'] as String),
      icone: json['icone'] as String,
      dataIso: json['dataIso'] as String,
    );
  }

  /// Identificador do item registrado.
  final String id;

  /// Nome do item descoberto.
  final String nome;

  /// Descrição narrativa do item.
  final String descricao;

  /// Efeito especial do item lendário.
  final EfeitoItem efeito;

  /// Identificador do ícone SVG.
  final String icone;

  /// Data da descoberta em formato ISO-8601.
  final String dataIso;

  /// Retorna uma cópia com os campos informados alterados.
  EntradaCodex copyWith({
    String? id,
    String? nome,
    String? descricao,
    EfeitoItem? efeito,
    String? icone,
    String? dataIso,
  }) {
    return EntradaCodex(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      descricao: descricao ?? this.descricao,
      efeito: efeito ?? this.efeito,
      icone: icone ?? this.icone,
      dataIso: dataIso ?? this.dataIso,
    );
  }

  /// Converte esta entrada do Codex para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'id': id,
    'nome': nome,
    'descricao': descricao,
    'efeito': efeito.name,
    'icone': icone,
    'dataIso': dataIso,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EntradaCodex &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          nome == other.nome &&
          descricao == other.descricao &&
          efeito == other.efeito &&
          icone == other.icone &&
          dataIso == other.dataIso;

  @override
  int get hashCode => Object.hash(id, nome, descricao, efeito, icone, dataIso);
}

/// Estatísticas e recordes acumulados entre partidas.
class RecordeMeta {
  /// Cria um registro de recordes com zeros por padrão.
  const RecordeMeta({
    this.maiorAndar = 0,
    this.partidasJogadas = 0,
    this.vitorias = 0,
    this.melhorFeiticoNome,
    this.melhorFeiticoEstrelas = 0,
  });

  /// Reconstrói [RecordeMeta] a partir de JSON.
  factory RecordeMeta.fromJson(Map<String, dynamic> json) {
    return RecordeMeta(
      maiorAndar: (json['maiorAndar'] as num?)?.toInt() ?? 0,
      partidasJogadas: (json['partidasJogadas'] as num?)?.toInt() ?? 0,
      vitorias: (json['vitorias'] as num?)?.toInt() ?? 0,
      melhorFeiticoNome: json['melhorFeiticoNome'] as String?,
      melhorFeiticoEstrelas:
          (json['melhorFeiticoEstrelas'] as num?)?.toInt() ?? 0,
    );
  }

  /// Maior andar alcançado em qualquer partida.
  final int maiorAndar;

  /// Total de partidas finalizadas ou iniciadas registradas.
  final int partidasJogadas;

  /// Total de vitórias contra o chefe final.
  final int vitorias;

  /// Texto/nome do feitiço mais criativo já conjurado, se houver.
  final String? melhorFeiticoNome;

  /// Nota em estrelas do melhor feitiço já registrado.
  final int melhorFeiticoEstrelas;

  /// Retorna uma cópia permitindo limpar [melhorFeiticoNome] com `null`.
  RecordeMeta copyWith({
    int? maiorAndar,
    int? partidasJogadas,
    int? vitorias,
    Object? melhorFeiticoNome = _ausente,
    int? melhorFeiticoEstrelas,
  }) {
    return RecordeMeta(
      maiorAndar: maiorAndar ?? this.maiorAndar,
      partidasJogadas: partidasJogadas ?? this.partidasJogadas,
      vitorias: vitorias ?? this.vitorias,
      melhorFeiticoNome: identical(melhorFeiticoNome, _ausente)
          ? this.melhorFeiticoNome
          : melhorFeiticoNome as String?,
      melhorFeiticoEstrelas:
          melhorFeiticoEstrelas ?? this.melhorFeiticoEstrelas,
    );
  }

  /// Converte estes recordes para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'maiorAndar': maiorAndar,
    'partidasJogadas': partidasJogadas,
    'vitorias': vitorias,
    'melhorFeiticoNome': melhorFeiticoNome,
    'melhorFeiticoEstrelas': melhorFeiticoEstrelas,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecordeMeta &&
          runtimeType == other.runtimeType &&
          maiorAndar == other.maiorAndar &&
          partidasJogadas == other.partidasJogadas &&
          vitorias == other.vitorias &&
          melhorFeiticoNome == other.melhorFeiticoNome &&
          melhorFeiticoEstrelas == other.melhorFeiticoEstrelas;

  @override
  int get hashCode => Object.hash(
    maiorAndar,
    partidasJogadas,
    vitorias,
    melhorFeiticoNome,
    melhorFeiticoEstrelas,
  );
}

/// Preferências persistentes de acessibilidade e feedback do jogador.
class ConfigJogo {
  /// Cria configurações de jogo com som, música, vibração e voz ativos.
  const ConfigJogo({
    this.reduzirMovimento = false,
    this.som = true,
    this.musica = true,
    this.vibracao = true,
    this.voz = true,
  });

  /// Reconstrói [ConfigJogo] a partir de JSON.
  factory ConfigJogo.fromJson(Map<String, dynamic> json) {
    return ConfigJogo(
      reduzirMovimento: json['reduzirMovimento'] as bool? ?? false,
      som: json['som'] as bool? ?? true,
      musica: json['musica'] as bool? ?? true,
      vibracao: json['vibracao'] as bool? ?? true,
      voz: json['voz'] as bool? ?? true,
    );
  }

  /// Reduz animações de tela, tremida e partículas.
  final bool reduzirMovimento;

  /// Habilita efeitos sonoros.
  final bool som;

  /// Habilita a música de fundo.
  final bool musica;

  /// Habilita resposta tátil.
  final bool vibracao;

  /// Habilita leitura em voz das falas do chefe.
  final bool voz;

  /// Retorna uma cópia com os campos informados alterados.
  ConfigJogo copyWith({
    bool? reduzirMovimento,
    bool? som,
    bool? musica,
    bool? vibracao,
    bool? voz,
  }) {
    return ConfigJogo(
      reduzirMovimento: reduzirMovimento ?? this.reduzirMovimento,
      som: som ?? this.som,
      musica: musica ?? this.musica,
      vibracao: vibracao ?? this.vibracao,
      voz: voz ?? this.voz,
    );
  }

  /// Converte estas configurações para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'reduzirMovimento': reduzirMovimento,
    'som': som,
    'musica': musica,
    'vibracao': vibracao,
    'voz': voz,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConfigJogo &&
          runtimeType == other.runtimeType &&
          reduzirMovimento == other.reduzirMovimento &&
          som == other.som &&
          musica == other.musica &&
          vibracao == other.vibracao &&
          voz == other.voz;

  @override
  int get hashCode => Object.hash(reduzirMovimento, som, musica, vibracao, voz);
}

/// Estado persistente de meta-progressão entre partidas.
class Meta {
  /// Cria o estado meta com valores padrão vazios.
  const Meta({
    this.ouro = 0,
    this.niveisMelhorias = const {},
    this.codex = const [],
    this.especiesVistas = const {},
    this.especiesDomadas = const {},
    this.recorde = const RecordeMeta(),
    this.config = const ConfigJogo(),
  });

  /// Cria uma instância limpa de meta-progressão para novos jogadores.
  const Meta.inicial() : this();

  /// Reconstrói [Meta] a partir de JSON.
  factory Meta.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> rawNiveis = json['niveisMelhorias'] == null
        ? const {}
        : Map<String, dynamic>.from(json['niveisMelhorias'] as Map);
    final niveis = <Melhoria, int>{};
    for (final entry in rawNiveis.entries) {
      final melhoria = _melhoriaPorNome(entry.key);
      if (melhoria != null) {
        niveis[melhoria] = (entry.value as num).toInt();
      }
    }
    return Meta(
      ouro: (json['ouro'] as num?)?.toInt() ?? 0,
      niveisMelhorias: Map<Melhoria, int>.unmodifiable(niveis),
      codex: List<EntradaCodex>.unmodifiable(
        (json['codex'] as List<dynamic>? ?? const []).map(
          (e) => EntradaCodex.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      ),
      especiesVistas: Set<String>.unmodifiable(
        (json['especiesVistas'] as List<dynamic>? ?? const []).map(
          (e) => e as String,
        ),
      ),
      especiesDomadas: Set<String>.unmodifiable(
        (json['especiesDomadas'] as List<dynamic>? ?? const []).map(
          (e) => e as String,
        ),
      ),
      recorde: json['recorde'] == null
          ? const RecordeMeta()
          : RecordeMeta.fromJson(
              Map<String, dynamic>.from(json['recorde'] as Map),
            ),
      config: json['config'] == null
          ? const ConfigJogo()
          : ConfigJogo.fromJson(
              Map<String, dynamic>.from(json['config'] as Map),
            ),
    );
  }

  /// Ouro disponível para gastar na Taverna.
  final int ouro;

  /// Nível atual comprado de cada [Melhoria].
  final Map<Melhoria, int> niveisMelhorias;

  /// Itens lendários registrados no Codex.
  final List<EntradaCodex> codex;

  /// Nomes das espécies de criaturas já vistas em combate.
  final Set<String> especiesVistas;

  /// Nomes das espécies de criaturas já domadas.
  final Set<String> especiesDomadas;

  /// Estatísticas e recordes gerais.
  final RecordeMeta recorde;

  /// Configurações de acessibilidade e áudio.
  final ConfigJogo config;

  /// Retorna o nível atual da [melhoria], ou `0` se ainda não comprada.
  int nivelDe(Melhoria melhoria) => niveisMelhorias[melhoria] ?? 0;

  /// Retorna uma cópia com os campos informados alterados.
  Meta copyWith({
    int? ouro,
    Map<Melhoria, int>? niveisMelhorias,
    List<EntradaCodex>? codex,
    Set<String>? especiesVistas,
    Set<String>? especiesDomadas,
    RecordeMeta? recorde,
    ConfigJogo? config,
  }) {
    return Meta(
      ouro: ouro ?? this.ouro,
      niveisMelhorias: niveisMelhorias ?? this.niveisMelhorias,
      codex: codex ?? this.codex,
      especiesVistas: especiesVistas ?? this.especiesVistas,
      especiesDomadas: especiesDomadas ?? this.especiesDomadas,
      recorde: recorde ?? this.recorde,
      config: config ?? this.config,
    );
  }

  /// Converte este estado meta para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'ouro': ouro,
    'niveisMelhorias': {
      for (final entry in niveisMelhorias.entries) entry.key.name: entry.value,
    },
    'codex': [for (final item in codex) item.toJson()],
    'especiesVistas': especiesVistas.toList()..sort(),
    'especiesDomadas': especiesDomadas.toList()..sort(),
    'recorde': recorde.toJson(),
    'config': config.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Meta &&
          runtimeType == other.runtimeType &&
          ouro == other.ouro &&
          _mapasIguais(niveisMelhorias, other.niveisMelhorias) &&
          _listasIguais(codex, other.codex) &&
          _conjuntosIguais(especiesVistas, other.especiesVistas) &&
          _conjuntosIguais(especiesDomadas, other.especiesDomadas) &&
          recorde == other.recorde &&
          config == other.config;

  @override
  int get hashCode => Object.hash(
    ouro,
    Object.hashAllUnordered([
      for (final entry in niveisMelhorias.entries)
        Object.hash(entry.key, entry.value),
    ]),
    Object.hashAll(codex),
    Object.hashAllUnordered(especiesVistas),
    Object.hashAllUnordered(especiesDomadas),
    recorde,
    config,
  );
}

bool _conjuntosIguais<T>(Set<T> a, Set<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  return a.containsAll(b);
}

bool _listasIguais<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _mapasIguais<K, V>(Map<K, V> a, Map<K, V> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (!b.containsKey(entry.key) || b[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}
