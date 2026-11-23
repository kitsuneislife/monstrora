import 'dart:convert';

import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';

/// Resultado imutável da validação de um JSON devolvido pela camada de IA.
class ResultadoValidacao<T> {
  const ResultadoValidacao._({
    required this.ehValido,
    this.valor,
    required this.ajustes,
    this.motivo,
  });

  /// Cria um resultado válido com [valor] e lista opcional de [ajustes].
  factory ResultadoValidacao.ok(T valor, [List<String> ajustes = const []]) {
    return ResultadoValidacao._(
      ehValido: true,
      valor: valor,
      ajustes: ajustes.isEmpty ? const [] : List<String>.unmodifiable(ajustes),
    );
  }

  /// Cria um resultado inválido descrevendo o [motivo] da falha.
  factory ResultadoValidacao.falhou(String motivo) {
    return ResultadoValidacao._(
      ehValido: false,
      ajustes: const [],
      motivo: motivo,
    );
  }

  /// Indica se a validação produziu um objeto utilizável.
  final bool ehValido;

  /// Valor validado quando [ehValido] for `true`; caso contrário `null`.
  final T? valor;

  /// Lista de correções aplicadas automaticamente durante a validação.
  final List<String> ajustes;

  /// Motivo da falha quando [ehValido] for `false`; caso contrário `null`.
  final String? motivo;

  /// Retorna [valor] quando [ehValido] for `true`, ou lança [StateError].
  T get valorObrigatorio {
    if (!ehValido) {
      throw StateError(
        'Resultado de validação inválido: ${motivo ?? "sem motivo"}.',
      );
    }
    return valor as T;
  }
}

const int _limiteMonstroNome = 30;
const int _limiteMonstroDescricao = 100;
const int _limiteMonstroPersonalidade = 40;
const int _limiteMonstroFala = 80;

const int _limiteEventoTitulo = 40;
const int _limiteEventoTexto = 220;
const int _limiteEventoRotulo = 30;
const int _limiteEventoResultado = 140;
const int _totalOpcoesEvento = 3;

const int _limiteVereditoInterpretacao = 60;
const int _limiteVereditoNarracao = 160;

const int _limiteItemNome = 30;
const int _limiteItemDescricao = 100;

const int _limiteChefeFala = 100;
const int _totalFalasChefe = 3;

final RegExp _regexBlocoMarkdown = RegExp(
  r'```(?:[a-zA-Z0-9_-]+)?\s*([\s\S]*?)\s*```',
);
final RegExp _regexControle = RegExp(r'[\x00-\x1F\x7F]+');
final RegExp _regexEspacosDuplos = RegExp(r' {2,}');

const List<OpcaoEvento> _opcoesPadraoEvento = [
  OpcaoEvento(
    rotulo: 'Observar com calma',
    resultado: 'Você analisa a sala por um instante e segue em frente.',
    efeito: EfeitoEvento.nada,
    intensidade: Intensidade.leve,
  ),
  OpcaoEvento(
    rotulo: 'Vasculhar o canto',
    resultado: 'Entre pedras soltas, você encontra algumas moedas esquecidas.',
    efeito: EfeitoEvento.ganhaOuro,
    intensidade: Intensidade.leve,
  ),
  OpcaoEvento(
    rotulo: 'Respirar fundo',
    resultado: 'Uma pausa breve renova um pouco do seu fôlego.',
    efeito: EfeitoEvento.cura,
    intensidade: Intensidade.leve,
  ),
];

const List<String> _falasPadraoChefe = [
  'Chegou a hora de testar tudo o que você aprendeu até aqui.',
  'Nada mal, mas agora vou levar este duelo a sério.',
  'Último ato! Mostre se merece mesmo sair desta masmorra.',
];

const Map<String, EfeitoEvento> _aliasesEfeitoEvento = {
  'ganha_ouro': EfeitoEvento.ganhaOuro,
  'perde_vida': EfeitoEvento.perdeVida,
  'ganha_item': EfeitoEvento.ganhaItem,
};

const Map<String, EfeitoItem> _aliasesEfeitoItem = {
  'roubo_vida': EfeitoItem.rouboVida,
  'segunda_chance': EfeitoItem.segundaChance,
};

/// Valida e normaliza um JSON cru de [ConteudoMonstro].
ResultadoValidacao<ConteudoMonstro> validarMonstro(String cru, {Rng? rng}) {
  final mapa = _decodificarMapa(cru);
  if (!mapa.ehValido) {
    return ResultadoValidacao.falhou(mapa.motivo!);
  }
  final ajustes = <String>[];
  return _validarMonstroMapa(mapa.valorObrigatorio, rng: rng, ajustes: ajustes);
}

/// Valida e normaliza um JSON cru de [ConteudoEvento].
ResultadoValidacao<ConteudoEvento> validarEvento(String cru) {
  final mapa = _decodificarMapa(cru);
  if (!mapa.ehValido) {
    return ResultadoValidacao.falhou(mapa.motivo!);
  }
  final ajustes = <String>[];
  return _validarEventoMapa(mapa.valorObrigatorio, ajustes: ajustes);
}

/// Valida e normaliza um JSON cru de [Andar].
ResultadoValidacao<Andar> validarAndar(String cru, {Rng? rng}) {
  final mapa = _decodificarMapa(cru);
  if (!mapa.ehValido) {
    return ResultadoValidacao.falhou(mapa.motivo!);
  }

  final dados = mapa.valorObrigatorio;
  final rawSalas = dados['salas'];
  if (rawSalas is! List) {
    return ResultadoValidacao.falhou(
      'Campo obrigatório "salas" ausente ou inválido.',
    );
  }

  final ajustes = <String>[];
  final salas = <ConteudoSala>[];
  for (var i = 0; i < rawSalas.length; i++) {
    final item = rawSalas[i];
    if (item is! Map) {
      return ResultadoValidacao.falhou(
        'Sala no índice $i não é um objeto JSON.',
      );
    }
    final salaMapa = Map<String, dynamic>.from(item);
    final rawIndice = salaMapa['indice'];
    if (rawIndice is! num) {
      return ResultadoValidacao.falhou(
        'Campo obrigatório "indice" ausente ou inválido na sala $i.',
      );
    }

    ConteudoMonstro? monstro;
    final rawMonstro = salaMapa['monstro'];
    if (rawMonstro != null) {
      if (rawMonstro is! Map) {
        return ResultadoValidacao.falhou(
          'Campo "monstro" inválido na sala $i.',
        );
      }
      final resMonstro = _validarMonstroMapa(
        Map<String, dynamic>.from(rawMonstro),
        rng: rng,
        ajustes: ajustes,
      );
      if (!resMonstro.ehValido) {
        return ResultadoValidacao.falhou(
          'Monstro inválido na sala $i: ${resMonstro.motivo}',
        );
      }
      monstro = resMonstro.valorObrigatorio;
    }

    ConteudoEvento? evento;
    final rawEvento = salaMapa['evento'];
    if (rawEvento != null) {
      if (rawEvento is! Map) {
        return ResultadoValidacao.falhou('Campo "evento" inválido na sala $i.');
      }
      final resEvento = _validarEventoMapa(
        Map<String, dynamic>.from(rawEvento),
        ajustes: ajustes,
      );
      if (!resEvento.ehValido) {
        return ResultadoValidacao.falhou(
          'Evento inválido na sala $i: ${resEvento.motivo}',
        );
      }
      evento = resEvento.valorObrigatorio;
    }

    salas.add(
      ConteudoSala(indice: rawIndice.toInt(), monstro: monstro, evento: evento),
    );
  }

  return ResultadoValidacao.ok(
    Andar(salas: List<ConteudoSala>.unmodifiable(salas)),
    ajustes,
  );
}

/// Valida e normaliza um JSON cru de [Veredito].
ResultadoValidacao<Veredito> validarVeredito(String cru) {
  final mapa = _decodificarMapa(cru);
  if (!mapa.ehValido) {
    return ResultadoValidacao.falhou(mapa.motivo!);
  }

  final dados = mapa.valorObrigatorio;
  for (final campo in const [
    'interpretacao',
    'efeito',
    'elemento',
    'potencia',
    'criatividade',
    'narracao',
  ]) {
    if (!_temCampo(dados, campo)) {
      return ResultadoValidacao.falhou('Campo obrigatório ausente: "$campo".');
    }
  }

  final ajustes = <String>[];
  final interpretacao = _higienizarTexto(
    dados['interpretacao'],
    campo: 'interpretacao',
    limite: _limiteVereditoInterpretacao,
    padrao: 'Tentativa mágica imprevista',
    ajustes: ajustes,
  );
  final efeito = _lerEnum(
    dados['efeito'],
    EfeitoFeitico.values,
    padrao: EfeitoFeitico.nada,
    campo: 'efeito',
    ajustes: ajustes,
  );
  final elemento = _lerEnum(
    dados['elemento'],
    Elemento.values,
    padrao: Elemento.nenhum,
    campo: 'elemento',
    ajustes: ajustes,
  );
  final potencia = _lerEnum(
    dados['potencia'],
    Potencia.values,
    padrao: Potencia.fraca,
    campo: 'potencia',
    ajustes: ajustes,
  );
  final criatividade = _lerCriatividade(dados['criatividade'], ajustes);
  final narracao = _higienizarTexto(
    dados['narracao'],
    campo: 'narracao',
    limite: _limiteVereditoNarracao,
    padrao:
        'Sua magia sai como um espirro. O monstro fica confuso, você também.',
    ajustes: ajustes,
  );

  return ResultadoValidacao.ok(
    Veredito(
      interpretacao: interpretacao,
      efeito: efeito,
      elemento: elemento,
      potencia: potencia,
      criatividade: criatividade,
      narracao: narracao,
    ),
    ajustes,
  );
}

/// Valida e normaliza um JSON cru de [NomeItem], respeitando [raridade].
ResultadoValidacao<NomeItem> validarItemNome(String cru, Raridade raridade) {
  final mapa = _decodificarMapa(cru);
  if (!mapa.ehValido) {
    return ResultadoValidacao.falhou(mapa.motivo!);
  }

  final dados = mapa.valorObrigatorio;
  for (final campo in const ['nome', 'descricao', 'icone']) {
    if (!_temCampo(dados, campo)) {
      return ResultadoValidacao.falhou('Campo obrigatório ausente: "$campo".');
    }
  }

  final ajustes = <String>[];
  final nome = _higienizarTexto(
    dados['nome'],
    campo: 'nome',
    limite: _limiteItemNome,
    padrao: 'Relíquia Antiga',
    ajustes: ajustes,
  );
  final descricao = _higienizarTexto(
    dados['descricao'],
    campo: 'descricao',
    limite: _limiteItemDescricao,
    padrao: 'Um equipamento gasto, mas ainda confiável na masmorra.',
    ajustes: ajustes,
  );
  final icone = _lerEnum(
    dados['icone'],
    IconeItem.values,
    padrao: IconeItem.espada,
    campo: 'icone',
    ajustes: ajustes,
  ).name;

  final Object? rawEfeito = _temCampo(dados, 'efeito')
      ? dados['efeito']
      : (_temCampo(dados, 'efeitoEspecial') ? dados['efeitoEspecial'] : null);
  var efeito = rawEfeito == null
      ? EfeitoItem.nenhum
      : _lerEnum(
          rawEfeito,
          EfeitoItem.values,
          padrao: EfeitoItem.nenhum,
          campo: 'efeito',
          ajustes: ajustes,
          aliases: _aliasesEfeitoItem,
        );

  final permiteEfeito =
      raridade == Raridade.epico || raridade == Raridade.lendario;
  if (!permiteEfeito && efeito != EfeitoItem.nenhum) {
    ajustes.add(
      'efeito "${efeito.name}" removido para raridade "${raridade.name}"',
    );
    efeito = EfeitoItem.nenhum;
  }

  return ResultadoValidacao.ok(
    NomeItem(
      nome: nome,
      descricao: descricao,
      efeitoEspecial: efeito,
      icone: icone,
    ),
    ajustes,
  );
}

/// Valida e normaliza um JSON cru de [ConteudoChefe] (formato plano ou aninhado).
ResultadoValidacao<ConteudoChefe> validarChefe(String cru, {Rng? rng}) {
  final mapa = _decodificarMapa(cru);
  if (!mapa.ehValido) {
    return ResultadoValidacao.falhou(mapa.motivo!);
  }

  final dados = mapa.valorObrigatorio;
  final rawFalas = dados.containsKey('falas')
      ? dados['falas']
      : dados['falasFases'];
  if (rawFalas is! List) {
    return ResultadoValidacao.falhou(
      'Campo obrigatório "falas" ausente ou inválido.',
    );
  }

  final ajustes = <String>[];
  final falas = <String>[];
  for (var i = 0; i < rawFalas.length && falas.length < _totalFalasChefe; i++) {
    falas.add(
      _higienizarTexto(
        rawFalas[i],
        campo: 'falas[$i]',
        limite: _limiteChefeFala,
        padrao: _falasPadraoChefe[i % _falasPadraoChefe.length],
        ajustes: ajustes,
      ),
    );
  }
  if (rawFalas.length > _totalFalasChefe) {
    ajustes.add('falas reduzidas de ${rawFalas.length} para $_totalFalasChefe');
  }
  if (falas.length < _totalFalasChefe) {
    final original = falas.length;
    while (falas.length < _totalFalasChefe) {
      falas.add(_falasPadraoChefe[falas.length]);
    }
    ajustes.add('falas completadas de $original para $_totalFalasChefe');
  }

  final Map<String, dynamic> fonteMonstro;
  final bool formatoAninhado = dados.containsKey('monstro');
  if (formatoAninhado) {
    final rawMonstro = dados['monstro'];
    if (rawMonstro is! Map) {
      return ResultadoValidacao.falhou('Campo "monstro" inválido no chefe.');
    }
    fonteMonstro = Map<String, dynamic>.from(rawMonstro);
  } else {
    fonteMonstro = dados;
  }

  final resMonstro = _validarMonstroMapa(
    fonteMonstro,
    rng: rng,
    ajustes: ajustes,
    limiteFala: _limiteChefeFala,
    personalidadeOpcional: !formatoAninhado,
    falaEntradaPadraoOpcional: !formatoAninhado ? falas.first : null,
  );
  if (!resMonstro.ehValido) {
    return ResultadoValidacao.falhou(resMonstro.motivo!);
  }

  return ResultadoValidacao.ok(
    ConteudoChefe(
      monstro: resMonstro.valorObrigatorio,
      falasFases: List<String>.unmodifiable(falas),
    ),
    ajustes,
  );
}

ResultadoValidacao<Map<String, dynamic>> _decodificarMapa(String cru) {
  final aparado = cru.trim();
  if (aparado.isEmpty) {
    return ResultadoValidacao.falhou('JSON vazio.');
  }

  Object? decodificado = _tentarJsonDecode(aparado);
  if (decodificado == null) {
    final match = _regexBlocoMarkdown.firstMatch(aparado);
    if (match != null) {
      final conteudo = (match.group(1) ?? '').trim();
      decodificado = _tentarJsonDecode(conteudo);
      if (decodificado == null) {
        final inicio = conteudo.indexOf('{');
        final fim = conteudo.lastIndexOf('}');
        if (inicio != -1 && fim > inicio) {
          decodificado = _tentarJsonDecode(conteudo.substring(inicio, fim + 1));
        }
      }
    }
  }

  if (decodificado == null) {
    return ResultadoValidacao.falhou('JSON inválido.');
  }
  if (decodificado is! Map) {
    return ResultadoValidacao.falhou('JSON raiz deve ser um objeto.');
  }
  if (decodificado.isEmpty) {
    return ResultadoValidacao.falhou('Objeto JSON vazio.');
  }
  return ResultadoValidacao.ok(Map<String, dynamic>.from(decodificado));
}

Object? _tentarJsonDecode(String texto) {
  if (texto.isEmpty) return null;
  try {
    return jsonDecode(texto);
  } catch (_) {
    return null;
  }
}

ResultadoValidacao<ConteudoMonstro> _validarMonstroMapa(
  Map<String, dynamic> dados, {
  required List<String> ajustes,
  Rng? rng,
  int limiteFala = _limiteMonstroFala,
  bool personalidadeOpcional = false,
  String? falaEntradaPadraoOpcional,
}) {
  for (final campo in const [
    'nome',
    'descricao',
    'aparencia',
    'elemento',
    'fraqueza',
  ]) {
    if (!_temCampo(dados, campo)) {
      return ResultadoValidacao.falhou('Campo obrigatório ausente: "$campo".');
    }
  }
  if (!personalidadeOpcional && !_temCampo(dados, 'personalidade')) {
    return ResultadoValidacao.falhou(
      'Campo obrigatório ausente: "personalidade".',
    );
  }

  final rawAparencia = dados['aparencia'];
  if (rawAparencia is! Map) {
    return ResultadoValidacao.falhou(
      'Campo obrigatório "aparencia" deve ser um objeto.',
    );
  }

  final temFalaEntrada =
      _temCampo(dados, 'fala_entrada') || _temCampo(dados, 'falaEntrada');
  if (falaEntradaPadraoOpcional == null && !temFalaEntrada) {
    return ResultadoValidacao.falhou(
      'Campo obrigatório ausente: "fala_entrada".',
    );
  }

  final temFalaDerrota =
      _temCampo(dados, 'fala_derrota') || _temCampo(dados, 'falaDerrota');
  if (!temFalaDerrota) {
    return ResultadoValidacao.falhou(
      'Campo obrigatório ausente: "fala_derrota".',
    );
  }

  final nome = _higienizarTexto(
    dados['nome'],
    campo: 'nome',
    limite: _limiteMonstroNome,
    padrao: 'Criatura Misteriosa',
    ajustes: ajustes,
  );
  final descricao = _higienizarTexto(
    dados['descricao'],
    campo: 'descricao',
    limite: _limiteMonstroDescricao,
    padrao: 'Um habitante estranho das profundezas da masmorra.',
    ajustes: ajustes,
  );
  final personalidade = _temCampo(dados, 'personalidade')
      ? _higienizarTexto(
          dados['personalidade'],
          campo: 'personalidade',
          limite: _limiteMonstroPersonalidade,
          padrao: 'desconfiado',
          ajustes: ajustes,
        )
      : 'imponente e calculista';

  final aparencia = _validarAparencia(
    Map<String, dynamic>.from(rawAparencia),
    ajustes,
  );

  final elemento = _lerEnum(
    dados['elemento'],
    Elemento.values,
    padrao: Elemento.nenhum,
    campo: 'elemento',
    ajustes: ajustes,
  );
  final fraqueza = _validarFraqueza(
    dados['fraqueza'],
    elemento: elemento,
    rng: rng,
    ajustes: ajustes,
  );

  final Object? rawFalaEntrada = _temCampo(dados, 'fala_entrada')
      ? dados['fala_entrada']
      : dados['falaEntrada'];
  final falaEntrada = temFalaEntrada
      ? _higienizarTexto(
          rawFalaEntrada,
          campo: 'fala_entrada',
          limite: limiteFala,
          padrao: 'Quem ousa entrar nesta sala?',
          ajustes: ajustes,
        )
      : falaEntradaPadraoOpcional!;

  final Object? rawFalaDerrota = _temCampo(dados, 'fala_derrota')
      ? dados['fala_derrota']
      : dados['falaDerrota'];
  final falaDerrota = _higienizarTexto(
    rawFalaDerrota,
    campo: 'fala_derrota',
    limite: limiteFala,
    padrao: 'Desta vez você levou a melhor.',
    ajustes: ajustes,
  );

  return ResultadoValidacao.ok(
    ConteudoMonstro(
      nome: nome,
      descricao: descricao,
      personalidade: personalidade,
      aparencia: aparencia,
      elemento: elemento,
      fraqueza: fraqueza,
      falaEntrada: falaEntrada,
      falaDerrota: falaDerrota,
    ),
    ajustes,
  );
}

AparenciaMonstro _validarAparencia(
  Map<String, dynamic> dados,
  List<String> ajustes,
) {
  final corpo = _lerEnum(
    dados['corpo'],
    CorpoMonstro.values,
    padrao: CorpoMonstro.values.first,
    campo: 'aparencia.corpo',
    ajustes: ajustes,
  );
  final cor = _lerEnum(
    dados['cor'],
    CorMonstro.values,
    padrao: CorMonstro.values.first,
    campo: 'aparencia.cor',
    ajustes: ajustes,
  );
  final olhos = _lerEnum(
    dados['olhos'],
    OlhosMonstro.values,
    padrao: OlhosMonstro.values.first,
    campo: 'aparencia.olhos',
    ajustes: ajustes,
  );
  final boca = _lerEnum(
    dados['boca'],
    BocaMonstro.values,
    padrao: BocaMonstro.values.first,
    campo: 'aparencia.boca',
    ajustes: ajustes,
  );
  final bracos = _lerEnum(
    dados['bracos'],
    BracosMonstro.values,
    padrao: BracosMonstro.values.first,
    campo: 'aparencia.bracos',
    ajustes: ajustes,
  );
  final pernas = _lerEnum(
    dados['pernas'],
    PernasMonstro.values,
    padrao: PernasMonstro.values.first,
    campo: 'aparencia.pernas',
    ajustes: ajustes,
  );

  final ChifresMonstro chifres;
  if (!_temCampo(dados, 'chifres')) {
    ajustes.add('aparencia.chifres ausente, ajustado para nenhum');
    chifres = ChifresMonstro.nenhum;
  } else {
    chifres = _lerEnum(
      dados['chifres'],
      ChifresMonstro.values,
      padrao: ChifresMonstro.nenhum,
      campo: 'aparencia.chifres',
      ajustes: ajustes,
    );
  }

  return AparenciaMonstro(
    corpo: corpo,
    cor: cor,
    olhos: olhos,
    boca: boca,
    bracos: bracos,
    pernas: pernas,
    chifres: chifres,
  );
}

Elemento _validarFraqueza(
  Object? valor, {
  required Elemento elemento,
  required List<String> ajustes,
  Rng? rng,
}) {
  final Elemento? reconhecido = _buscarEnum(valor, Elemento.values);
  if (reconhecido != null &&
      reconhecido != Elemento.nenhum &&
      reconhecido != elemento) {
    return reconhecido;
  }

  final candidatas = [
    for (final e in Elemento.values)
      if (e != Elemento.nenhum && e != elemento) e,
  ];
  final escolhida = rng != null
      ? rng.escolher(candidatas)
      : candidatas[elemento == Elemento.nenhum
            ? 0
            : elemento.index % candidatas.length];
  ajustes.add('fraqueza ajustada para "${escolhida.name}"');
  return escolhida;
}

ResultadoValidacao<ConteudoEvento> _validarEventoMapa(
  Map<String, dynamic> dados, {
  required List<String> ajustes,
}) {
  for (final campo in const ['titulo', 'texto', 'opcoes']) {
    if (!_temCampo(dados, campo)) {
      return ResultadoValidacao.falhou('Campo obrigatório ausente: "$campo".');
    }
  }

  final rawOpcoes = dados['opcoes'];
  if (rawOpcoes is! List) {
    return ResultadoValidacao.falhou(
      'Campo obrigatório "opcoes" deve ser uma lista.',
    );
  }

  final titulo = _higienizarTexto(
    dados['titulo'],
    campo: 'titulo',
    limite: _limiteEventoTitulo,
    padrao: 'Encontro Inesperado',
    ajustes: ajustes,
  );
  final texto = _higienizarTexto(
    dados['texto'],
    campo: 'texto',
    limite: _limiteEventoTexto,
    padrao: 'Você encontra algo curioso no meio do corredor da masmorra.',
    ajustes: ajustes,
  );

  final opcoes = <OpcaoEvento>[];
  var ignoradas = 0;
  for (var i = 0; i < rawOpcoes.length; i++) {
    final item = rawOpcoes[i];
    if (item is! Map) {
      ignoradas++;
      continue;
    }
    if (opcoes.length >= _totalOpcoesEvento) {
      continue;
    }
    final opcaoMapa = Map<String, dynamic>.from(item);
    for (final campo in const [
      'rotulo',
      'resultado',
      'efeito',
      'intensidade',
    ]) {
      if (!_temCampo(opcaoMapa, campo)) {
        return ResultadoValidacao.falhou(
          'Campo obrigatório ausente em opcoes[$i]: "$campo".',
        );
      }
    }

    final rotulo = _higienizarTexto(
      opcaoMapa['rotulo'],
      campo: 'opcoes[$i].rotulo',
      limite: _limiteEventoRotulo,
      padrao: 'Seguir adiante',
      ajustes: ajustes,
    );
    final resultado = _higienizarTexto(
      opcaoMapa['resultado'],
      campo: 'opcoes[$i].resultado',
      limite: _limiteEventoResultado,
      padrao: 'Nada acontece e você segue seu caminho.',
      ajustes: ajustes,
    );
    final efeito = _lerEnum(
      opcaoMapa['efeito'],
      EfeitoEvento.values,
      padrao: EfeitoEvento.nada,
      campo: 'opcoes[$i].efeito',
      ajustes: ajustes,
      aliases: _aliasesEfeitoEvento,
    );
    final intensidade = _lerEnum(
      opcaoMapa['intensidade'],
      Intensidade.values,
      padrao: Intensidade.leve,
      campo: 'opcoes[$i].intensidade',
      ajustes: ajustes,
    );

    opcoes.add(
      OpcaoEvento(
        rotulo: rotulo,
        resultado: resultado,
        efeito: efeito,
        intensidade: intensidade,
      ),
    );
  }

  if (ignoradas > 0) {
    ajustes.add('$ignoradas opção(ões) inválida(s) ignorada(s)');
  }
  final validasOriginais = rawOpcoes.length - ignoradas;
  if (validasOriginais > _totalOpcoesEvento) {
    ajustes.add(
      'opcoes reduzidas de $validasOriginais para $_totalOpcoesEvento',
    );
  }
  if (opcoes.length < _totalOpcoesEvento) {
    final antes = opcoes.length;
    while (opcoes.length < _totalOpcoesEvento) {
      opcoes.add(_opcoesPadraoEvento[opcoes.length]);
    }
    ajustes.add('opcoes completadas de $antes para $_totalOpcoesEvento');
  }

  return ResultadoValidacao.ok(
    ConteudoEvento(
      titulo: titulo,
      texto: texto,
      opcoes: List<OpcaoEvento>.unmodifiable(opcoes),
    ),
    ajustes,
  );
}

int _lerCriatividade(Object? valor, List<String> ajustes) {
  int? convertido;
  var coagido = false;

  if (valor is int) {
    convertido = valor;
  } else if (valor is num) {
    convertido = valor.round();
    coagido = true;
  } else if (valor is String) {
    final limpo = valor.trim();
    convertido = int.tryParse(limpo) ?? double.tryParse(limpo)?.round();
    coagido = true;
  }

  if (convertido == null) {
    ajustes.add(
      'criatividade inválida, ajustada para ${Regras.criatividadeMin}',
    );
    return Regras.criatividadeMin;
  }

  final limitado = convertido.clamp(
    Regras.criatividadeMin,
    Regras.criatividadeMax,
  );
  if (coagido || limitado != convertido) {
    ajustes.add('criatividade ajustada para $limitado');
  }
  return limitado;
}

T _lerEnum<T extends Enum>(
  Object? valor,
  List<T> valores, {
  required T padrao,
  required String campo,
  required List<String> ajustes,
  Map<String, T> aliases = const {},
}) {
  final encontrado = _buscarEnum(valor, valores, aliases: aliases);
  if (encontrado != null) {
    return encontrado;
  }
  ajustes.add('$campo inválido, ajustado para "${padrao.name}"');
  return padrao;
}

T? _buscarEnum<T extends Enum>(
  Object? valor,
  List<T> valores, {
  Map<String, T> aliases = const {},
}) {
  if (valor is! String) return null;
  for (final item in valores) {
    if (item.name == valor) {
      return item;
    }
  }
  return aliases[valor];
}

String _higienizarTexto(
  Object? valor, {
  required String campo,
  required int limite,
  required String padrao,
  required List<String> ajustes,
}) {
  if (valor is! String) {
    ajustes.add('$campo não é texto, substituído por padrão');
    return padrao;
  }

  var texto = valor;
  var alterado = false;
  if (_regexControle.hasMatch(texto)) {
    texto = texto.replaceAll(_regexControle, ' ');
    texto = texto.replaceAll(_regexEspacosDuplos, ' ');
    alterado = true;
  }
  final aparado = texto.trim();
  if (aparado != texto) {
    alterado = true;
  }
  texto = aparado;

  if (texto.isEmpty) {
    ajustes.add('$campo vazio, substituído por padrão');
    return padrao;
  }

  if (texto.length > limite) {
    texto = '${texto.substring(0, limite - 1)}…';
    ajustes.add('$campo cortado para $limite caracteres');
    return texto;
  }

  if (alterado) {
    ajustes.add('$campo higienizado');
  }
  return texto;
}

bool _temCampo(Map<String, dynamic> dados, String chave) {
  return dados.containsKey(chave) && dados[chave] != null;
}
