import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';

/// Afinidades elementais de monstros e feitiços.
enum Elemento { fogo, gelo, raio, terra, sombra, luz, nenhum }

/// Efeitos mecânicos possíveis de um feitiço interpretado.
enum EfeitoFeitico {
  dano,
  cura,
  escudo,
  atordoar,
  enfraquecer,
  queimar,
  congelar,
  fugir,
  nada,
}

/// Faixa de potência atribuída ao feitiço pelo juiz.
enum Potencia { fraca, media, forte }

/// Efeitos mecânicos possíveis em opções de eventos.
enum EfeitoEvento { ganhaOuro, perdeVida, ganhaItem, cura, maldicao, nada }

/// Grau de impacto do efeito de um evento.
enum Intensidade { leve, media, forte }

/// Combinação modular de peças visuais que formam um monstro.
class AparenciaMonstro {
  /// Cria uma aparência completa usando os enums do Monster Builder Pack.
  const AparenciaMonstro({
    required this.corpo,
    required this.cor,
    required this.olhos,
    required this.boca,
    required this.bracos,
    required this.pernas,
    this.chifres = ChifresMonstro.nenhum,
  });

  /// Reconstrói [AparenciaMonstro] a partir de JSON.
  factory AparenciaMonstro.fromJson(Map<String, dynamic> json) {
    return AparenciaMonstro(
      corpo: CorpoMonstro.values.byName(json['corpo'] as String),
      cor: CorMonstro.values.byName(json['cor'] as String),
      olhos: OlhosMonstro.values.byName(json['olhos'] as String),
      boca: BocaMonstro.values.byName(json['boca'] as String),
      bracos: BracosMonstro.values.byName(json['bracos'] as String),
      pernas: PernasMonstro.values.byName(json['pernas'] as String),
      chifres: ChifresMonstro.values.byName(
        json['chifres'] as String? ?? ChifresMonstro.nenhum.name,
      ),
    );
  }

  /// Formato do tronco.
  final CorpoMonstro corpo;

  /// Paleta aplicada às partes coloridas.
  final CorMonstro cor;

  /// Variante de olhos.
  final OlhosMonstro olhos;

  /// Variante de boca.
  final BocaMonstro boca;

  /// Variante de braços.
  final BracosMonstro bracos;

  /// Variante de pernas.
  final PernasMonstro pernas;

  /// Variante de chifres/ornamentos ou [ChifresMonstro.nenhum].
  final ChifresMonstro chifres;

  /// Retorna uma cópia com os campos informados alterados.
  AparenciaMonstro copyWith({
    CorpoMonstro? corpo,
    CorMonstro? cor,
    OlhosMonstro? olhos,
    BocaMonstro? boca,
    BracosMonstro? bracos,
    PernasMonstro? pernas,
    ChifresMonstro? chifres,
  }) {
    return AparenciaMonstro(
      corpo: corpo ?? this.corpo,
      cor: cor ?? this.cor,
      olhos: olhos ?? this.olhos,
      boca: boca ?? this.boca,
      bracos: bracos ?? this.bracos,
      pernas: pernas ?? this.pernas,
      chifres: chifres ?? this.chifres,
    );
  }

  /// Converte esta aparência para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'corpo': corpo.name,
    'cor': cor.name,
    'olhos': olhos.name,
    'boca': boca.name,
    'bracos': bracos.name,
    'pernas': pernas.name,
    'chifres': chifres.name,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AparenciaMonstro &&
          runtimeType == other.runtimeType &&
          corpo == other.corpo &&
          cor == other.cor &&
          olhos == other.olhos &&
          boca == other.boca &&
          bracos == other.bracos &&
          pernas == other.pernas &&
          chifres == other.chifres;

  @override
  int get hashCode =>
      Object.hash(corpo, cor, olhos, boca, bracos, pernas, chifres);
}

/// Conteúdo narrativo e visual de um monstro validado pela camada de IA.
class ConteudoMonstro {
  /// Cria o conteúdo descritivo de um monstro.
  const ConteudoMonstro({
    required this.nome,
    required this.descricao,
    required this.personalidade,
    required this.aparencia,
    required this.elemento,
    required this.fraqueza,
    required this.falaEntrada,
    required this.falaDerrota,
  });

  /// Reconstrói [ConteudoMonstro] a partir de JSON.
  factory ConteudoMonstro.fromJson(Map<String, dynamic> json) {
    return ConteudoMonstro(
      nome: json['nome'] as String,
      descricao: json['descricao'] as String,
      personalidade: json['personalidade'] as String,
      aparencia: AparenciaMonstro.fromJson(
        Map<String, dynamic>.from(json['aparencia'] as Map),
      ),
      elemento: Elemento.values.byName(json['elemento'] as String),
      fraqueza: Elemento.values.byName(json['fraqueza'] as String),
      falaEntrada: json['falaEntrada'] as String,
      falaDerrota: json['falaDerrota'] as String,
    );
  }

  /// Nome do monstro.
  final String nome;

  /// Descrição breve exibida no encontro.
  final String descricao;

  /// Traço de comportamento que orienta a narração.
  final String personalidade;

  /// Peças visuais do monstro.
  final AparenciaMonstro aparencia;

  /// Elemento dominante do monstro.
  final Elemento elemento;

  /// Elemento ao qual o monstro é vulnerável.
  final Elemento fraqueza;

  /// Fala ao entrar em combate.
  final String falaEntrada;

  /// Fala ao ser derrotado.
  final String falaDerrota;

  /// Retorna uma cópia com os campos informados alterados.
  ConteudoMonstro copyWith({
    String? nome,
    String? descricao,
    String? personalidade,
    AparenciaMonstro? aparencia,
    Elemento? elemento,
    Elemento? fraqueza,
    String? falaEntrada,
    String? falaDerrota,
  }) {
    return ConteudoMonstro(
      nome: nome ?? this.nome,
      descricao: descricao ?? this.descricao,
      personalidade: personalidade ?? this.personalidade,
      aparencia: aparencia ?? this.aparencia,
      elemento: elemento ?? this.elemento,
      fraqueza: fraqueza ?? this.fraqueza,
      falaEntrada: falaEntrada ?? this.falaEntrada,
      falaDerrota: falaDerrota ?? this.falaDerrota,
    );
  }

  /// Converte este conteúdo de monstro para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'nome': nome,
    'descricao': descricao,
    'personalidade': personalidade,
    'aparencia': aparencia.toJson(),
    'elemento': elemento.name,
    'fraqueza': fraqueza.name,
    'falaEntrada': falaEntrada,
    'falaDerrota': falaDerrota,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConteudoMonstro &&
          runtimeType == other.runtimeType &&
          nome == other.nome &&
          descricao == other.descricao &&
          personalidade == other.personalidade &&
          aparencia == other.aparencia &&
          elemento == other.elemento &&
          fraqueza == other.fraqueza &&
          falaEntrada == other.falaEntrada &&
          falaDerrota == other.falaDerrota;

  @override
  int get hashCode => Object.hash(
    nome,
    descricao,
    personalidade,
    aparencia,
    elemento,
    fraqueza,
    falaEntrada,
    falaDerrota,
  );
}

/// Opção de escolha dentro de um evento narrativo.
class OpcaoEvento {
  /// Cria uma opção de evento imutável.
  const OpcaoEvento({
    required this.rotulo,
    required this.resultado,
    required this.efeito,
    required this.intensidade,
  });

  /// Reconstrói [OpcaoEvento] a partir de JSON.
  factory OpcaoEvento.fromJson(Map<String, dynamic> json) {
    return OpcaoEvento(
      rotulo: json['rotulo'] as String,
      resultado: json['resultado'] as String,
      efeito: EfeitoEvento.values.byName(json['efeito'] as String),
      intensidade: Intensidade.values.byName(json['intensidade'] as String),
    );
  }

  /// Texto do botão apresentado ao jogador.
  final String rotulo;

  /// Texto narrativo exibido após escolher a opção.
  final String resultado;

  /// Consequência mecânica da escolha.
  final EfeitoEvento efeito;

  /// Intensidade aplicada ao [efeito].
  final Intensidade intensidade;

  /// Retorna uma cópia com os campos informados alterados.
  OpcaoEvento copyWith({
    String? rotulo,
    String? resultado,
    EfeitoEvento? efeito,
    Intensidade? intensidade,
  }) {
    return OpcaoEvento(
      rotulo: rotulo ?? this.rotulo,
      resultado: resultado ?? this.resultado,
      efeito: efeito ?? this.efeito,
      intensidade: intensidade ?? this.intensidade,
    );
  }

  /// Converte esta opção para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'rotulo': rotulo,
    'resultado': resultado,
    'efeito': efeito.name,
    'intensidade': intensidade.name,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OpcaoEvento &&
          runtimeType == other.runtimeType &&
          rotulo == other.rotulo &&
          resultado == other.resultado &&
          efeito == other.efeito &&
          intensidade == other.intensidade;

  @override
  int get hashCode => Object.hash(rotulo, resultado, efeito, intensidade);
}

/// Evento narrativo de uma sala com texto e opções de escolha.
class ConteudoEvento {
  /// Cria um evento com [titulo], [texto] e lista de [opcoes].
  const ConteudoEvento({
    required this.titulo,
    required this.texto,
    required this.opcoes,
  });

  /// Reconstrói [ConteudoEvento] a partir de JSON.
  factory ConteudoEvento.fromJson(Map<String, dynamic> json) {
    return ConteudoEvento(
      titulo: json['titulo'] as String,
      texto: json['texto'] as String,
      opcoes: List<OpcaoEvento>.unmodifiable(
        (json['opcoes'] as List<dynamic>).map(
          (e) => OpcaoEvento.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      ),
    );
  }

  /// Título do encontro.
  final String titulo;

  /// Descrição narrativa apresentada ao jogador.
  final String texto;

  /// Lista de opções disponíveis no evento.
  final List<OpcaoEvento> opcoes;

  /// Retorna uma cópia com os campos informados alterados.
  ConteudoEvento copyWith({
    String? titulo,
    String? texto,
    List<OpcaoEvento>? opcoes,
  }) {
    return ConteudoEvento(
      titulo: titulo ?? this.titulo,
      texto: texto ?? this.texto,
      opcoes: opcoes ?? this.opcoes,
    );
  }

  /// Converte este evento para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'titulo': titulo,
    'texto': texto,
    'opcoes': [for (final o in opcoes) o.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConteudoEvento &&
          runtimeType == other.runtimeType &&
          titulo == other.titulo &&
          texto == other.texto &&
          _listasIguais(opcoes, other.opcoes);

  @override
  int get hashCode => Object.hash(titulo, texto, Object.hashAll(opcoes));
}

/// Conteúdo do chefe final da masmorra, estendendo [ConteudoMonstro] com falas de fase.
class ConteudoChefe {
  /// Cria o conteúdo do chefe com dados base em [monstro] e suas 3 [falasFases].
  const ConteudoChefe({required this.monstro, required this.falasFases});

  /// Reconstrói [ConteudoChefe] a partir de JSON (aninhado ou plano).
  factory ConteudoChefe.fromJson(Map<String, dynamic> json) {
    final Object? rawMonstro = json['monstro'];
    final ConteudoMonstro base = rawMonstro is Map
        ? ConteudoMonstro.fromJson(Map<String, dynamic>.from(rawMonstro))
        : ConteudoMonstro.fromJson(json);
    return ConteudoChefe(
      monstro: base,
      falasFases: List<String>.unmodifiable(
        (json['falasFases'] as List<dynamic>).map((e) => e as String),
      ),
    );
  }

  /// Dados base do chefe compatíveis com [ConteudoMonstro].
  final ConteudoMonstro monstro;

  /// Três falas marcando entrada e transições de fase do chefe.
  final List<String> falasFases;

  /// Nome do chefe.
  String get nome => monstro.nome;

  /// Descrição do chefe.
  String get descricao => monstro.descricao;

  /// Personalidade do chefe.
  String get personalidade => monstro.personalidade;

  /// Aparência do chefe.
  AparenciaMonstro get aparencia => monstro.aparencia;

  /// Elemento do chefe.
  Elemento get elemento => monstro.elemento;

  /// Fraqueza elemental do chefe.
  Elemento get fraqueza => monstro.fraqueza;

  /// Fala inicial ao entrar na sala do chefe.
  String get falaEntrada => monstro.falaEntrada;

  /// Fala ao ser derrotado.
  String get falaDerrota => monstro.falaDerrota;

  /// Retorna uma cópia com os campos informados alterados.
  ConteudoChefe copyWith({ConteudoMonstro? monstro, List<String>? falasFases}) {
    return ConteudoChefe(
      monstro: monstro ?? this.monstro,
      falasFases: falasFases ?? this.falasFases,
    );
  }

  /// Converte este conteúdo de chefe para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'monstro': monstro.toJson(),
    'falasFases': falasFases,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConteudoChefe &&
          runtimeType == other.runtimeType &&
          monstro == other.monstro &&
          _listasIguais(falasFases, other.falasFases);

  @override
  int get hashCode => Object.hash(monstro, Object.hashAll(falasFases));
}

/// Batismo narrativo devolvido pela IA para um item sorteado.
class NomeItem {
  /// Cria um batismo de item com [nome], [descricao], [efeitoEspecial] e [icone].
  const NomeItem({
    required this.nome,
    required this.descricao,
    this.efeitoEspecial = EfeitoItem.nenhum,
    required this.icone,
  });

  /// Reconstrói [NomeItem] a partir de JSON.
  factory NomeItem.fromJson(Map<String, dynamic> json) {
    return NomeItem(
      nome: json['nome'] as String,
      descricao: json['descricao'] as String,
      efeitoEspecial: EfeitoItem.values.byName(
        json['efeitoEspecial'] as String? ?? EfeitoItem.nenhum.name,
      ),
      icone: json['icone'] as String,
    );
  }

  /// Nome escolhido para o item.
  final String nome;

  /// Descrição curta para o cartão do item.
  final String descricao;

  /// Efeito especial sugerido/validado para o item.
  final EfeitoItem efeitoEspecial;

  /// Identificador do ícone SVG.
  final String icone;

  /// Retorna uma cópia com os campos informados alterados.
  NomeItem copyWith({
    String? nome,
    String? descricao,
    EfeitoItem? efeitoEspecial,
    String? icone,
  }) {
    return NomeItem(
      nome: nome ?? this.nome,
      descricao: descricao ?? this.descricao,
      efeitoEspecial: efeitoEspecial ?? this.efeitoEspecial,
      icone: icone ?? this.icone,
    );
  }

  /// Converte este batismo de item para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'nome': nome,
    'descricao': descricao,
    'efeitoEspecial': efeitoEspecial.name,
    'icone': icone,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NomeItem &&
          runtimeType == other.runtimeType &&
          nome == other.nome &&
          descricao == other.descricao &&
          efeitoEspecial == other.efeitoEspecial &&
          icone == other.icone;

  @override
  int get hashCode => Object.hash(nome, descricao, efeitoEspecial, icone);
}

/// Julgamento qualitativo de um feitiço livre antes do cálculo numérico.
class Veredito {
  /// Cria um veredito de feitiço livre imutável.
  const Veredito({
    required this.interpretacao,
    required this.efeito,
    required this.elemento,
    required this.potencia,
    required this.criatividade,
    required this.narracao,
  });

  /// Reconstrói [Veredito] a partir de JSON.
  factory Veredito.fromJson(Map<String, dynamic> json) {
    return Veredito(
      interpretacao: json['interpretacao'] as String,
      efeito: EfeitoFeitico.values.byName(json['efeito'] as String),
      elemento: Elemento.values.byName(json['elemento'] as String),
      potencia: Potencia.values.byName(json['potencia'] as String),
      criatividade: (json['criatividade'] as num).toInt(),
      narracao: json['narracao'] as String,
    );
  }

  /// Interpretação resumida da ação do jogador.
  final String interpretacao;

  /// Categoria de efeito produzida pelo feitiço.
  final EfeitoFeitico efeito;

  /// Elemento da magia conjurada.
  final Elemento elemento;

  /// Faixa de força da conjuração.
  final Potencia potencia;

  /// Nota de criatividade (1 a 5).
  final int criatividade;

  /// Texto narrativo exibido na resolução do feitiço.
  final String narracao;

  /// Retorna uma cópia com os campos informados alterados.
  Veredito copyWith({
    String? interpretacao,
    EfeitoFeitico? efeito,
    Elemento? elemento,
    Potencia? potencia,
    int? criatividade,
    String? narracao,
  }) {
    return Veredito(
      interpretacao: interpretacao ?? this.interpretacao,
      efeito: efeito ?? this.efeito,
      elemento: elemento ?? this.elemento,
      potencia: potencia ?? this.potencia,
      criatividade: criatividade ?? this.criatividade,
      narracao: narracao ?? this.narracao,
    );
  }

  /// Converte este veredito para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'interpretacao': interpretacao,
    'efeito': efeito.name,
    'elemento': elemento.name,
    'potencia': potencia.name,
    'criatividade': criatividade,
    'narracao': narracao,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Veredito &&
          runtimeType == other.runtimeType &&
          interpretacao == other.interpretacao &&
          efeito == other.efeito &&
          elemento == other.elemento &&
          potencia == other.potencia &&
          criatividade == other.criatividade &&
          narracao == other.narracao;

  @override
  int get hashCode => Object.hash(
    interpretacao,
    efeito,
    elemento,
    potencia,
    criatividade,
    narracao,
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
