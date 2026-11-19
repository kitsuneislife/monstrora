import 'dart:io';

const _diretorioAssets = 'assets/monstros';
const _caminhoPadraoSaida = 'lib/game/modelos/partes_monstro.dart';

/// Mapeamento ordenado das cores do schema (`ia.md`) para os tokens do Kenney.
const _cores = <_CorConfig>[
  _CorConfig(enumName: 'verde', tokenKenney: 'green'),
  _CorConfig(enumName: 'azul', tokenKenney: 'blue'),
  _CorConfig(enumName: 'vermelho', tokenKenney: 'red'),
  _CorConfig(enumName: 'amarelo', tokenKenney: 'yellow'),
  _CorConfig(
    enumName: 'roxo',
    tokenKenney: 'dark',
    doc: 'No pacote Kenney Monster Builder Pack, a 6a cor chama-se `dark`.',
  ),
  _CorConfig(enumName: 'branco', tokenKenney: 'white'),
];

final _mapaCoresPorToken = <String, _CorConfig>{
  for (final cor in _cores) cor.tokenKenney: cor,
};

final _padraoParteColoridaComLetra = RegExp(
  r'^(body|arm|leg)_([a-z]+)([A-Z])\.png$',
);
final _padraoDetalhe = RegExp(r'^detail_([a-z]+)_([a-z0-9_]+)\.png$');

void main(List<String> args) {
  final caminhoSaida = _resolverSaida(args);
  final diretorio = Directory(_diretorioAssets);
  if (!diretorio.existsSync()) {
    stderr.writeln('Erro: diretorio $_diretorioAssets nao encontrado.');
    exitCode = 1;
    return;
  }

  final arquivosPng = _listarPngsOrdenados(diretorio);
  if (arquivosPng.isEmpty) {
    stderr.writeln('Erro: nenhum PNG encontrado em $_diretorioAssets.');
    exitCode = 1;
    return;
  }

  final catalogo = _CatalogoPartes.analisar(arquivosPng);
  final codigo = _gerarCodigoDart(catalogo);

  final arquivoSaida = File(caminhoSaida);
  arquivoSaida.parent.createSync(recursive: true);
  arquivoSaida.writeAsStringSync(codigo);

  stdout.writeln(
    'Gerado $caminhoSaida (${catalogo.totalArquivos} PNGs processados).',
  );
}

String _resolverSaida(List<String> args) {
  for (final arg in args) {
    if (arg.startsWith('--saida=')) {
      return arg.substring('--saida='.length);
    }
  }
  return _caminhoPadraoSaida;
}

List<String> _listarPngsOrdenados(Directory diretorio) {
  final nomes = <String>[];
  for (final entidade in diretorio.listSync(followLinks: false)) {
    if (entidade is! File) continue;
    final nome = _nomeBase(entidade.path);
    if (nome.toLowerCase().endsWith('.png')) {
      nomes.add(nome);
    }
  }
  nomes.sort();
  return nomes;
}

String _nomeBase(String caminho) {
  final idxBarra = caminho.lastIndexOf('/');
  final idxContraBarra = caminho.lastIndexOf(r'\');
  final idx = idxBarra > idxContraBarra ? idxBarra : idxContraBarra;
  return idx >= 0 ? caminho.substring(idx + 1) : caminho;
}

class _CorConfig {
  const _CorConfig({
    required this.enumName,
    required this.tokenKenney,
    this.doc,
  });

  final String enumName;
  final String tokenKenney;
  final String? doc;
}

class _CatalogoPartes {
  _CatalogoPartes({
    required this.corpos,
    required this.bracos,
    required this.pernas,
    required this.chifres,
    required this.olhos,
    required this.bocas,
    required this.totalArquivos,
  });

  final Map<String, Map<String, String>> corpos;
  final Map<String, Map<String, String>> bracos;
  final Map<String, Map<String, String>> pernas;
  final Map<String, Map<String, String>> chifres;
  final Map<String, String> olhos;
  final Map<String, String> bocas;
  final int totalArquivos;

  static _CatalogoPartes analisar(List<String> nomesPng) {
    final corpos = <String, Map<String, String>>{};
    final bracos = <String, Map<String, String>>{};
    final pernas = <String, Map<String, String>>{};
    final chifres = <String, Map<String, String>>{};
    final olhos = <String, String>{};
    final bocas = <String, String>{};

    for (final nome in nomesPng) {
      final caminho = '$_diretorioAssets/$nome';
      final matchColorida = _padraoParteColoridaComLetra.firstMatch(nome);
      if (matchColorida != null) {
        final categoria = matchColorida.group(1)!;
        final corKenney = matchColorida.group(2)!;
        final variante = _paraCamelCase(matchColorida.group(3)!);
        final cor = _exigirCor(corKenney, nome);

        final destino = switch (categoria) {
          'body' => corpos,
          'arm' => bracos,
          'leg' => pernas,
          _ => throw FormatException('Categoria inesperada: $categoria'),
        };
        destino.putIfAbsent(variante, () => <String, String>{})[cor.enumName] =
            caminho;
        continue;
      }

      final matchDetalhe = _padraoDetalhe.firstMatch(nome);
      if (matchDetalhe != null) {
        final corKenney = matchDetalhe.group(1)!;
        final variante = _paraCamelCase(matchDetalhe.group(2)!);
        final cor = _exigirCor(corKenney, nome);
        chifres.putIfAbsent(variante, () => <String, String>{})[cor.enumName] =
            caminho;
        continue;
      }

      if (nome.startsWith('eye_') && nome.endsWith('.png')) {
        final bruto = nome.substring(
          'eye_'.length,
          nome.length - '.png'.length,
        );
        final variante = _paraCamelCase(bruto);
        _inserirUnico(olhos, variante, caminho, nome);
        continue;
      }

      if (nome.startsWith('mouth') && nome.endsWith('.png')) {
        var bruto = nome.substring('mouth'.length, nome.length - '.png'.length);
        if (bruto.startsWith('_')) bruto = bruto.substring(1);
        final variante = _paraCamelCase(bruto);
        _inserirUnico(bocas, variante, caminho, nome);
        continue;
      }

      throw FormatException('Arquivo PNG nao reconhecido: $nome');
    }

    _validarGrupoColorido('CorpoMonstro', corpos);
    _validarGrupoColorido('BracosMonstro', bracos);
    _validarGrupoColorido('PernasMonstro', pernas);
    _validarGrupoColorido('ChifresMonstro', chifres);

    if (olhos.isEmpty) {
      throw const FormatException('Nenhuma variante de OlhosMonstro.');
    }
    if (bocas.isEmpty) {
      throw const FormatException('Nenhuma variante de BocaMonstro.');
    }

    return _CatalogoPartes(
      corpos: _ordenarMapaColorido(corpos),
      bracos: _ordenarMapaColorido(bracos),
      pernas: _ordenarMapaColorido(pernas),
      chifres: _ordenarMapaColorido(chifres),
      olhos: _ordenarMapaSimples(olhos),
      bocas: _ordenarMapaSimples(bocas),
      totalArquivos: nomesPng.length,
    );
  }

  static _CorConfig _exigirCor(String tokenKenney, String nomeArquivo) {
    final cor = _mapaCoresPorToken[tokenKenney];
    if (cor == null) {
      throw FormatException(
        'Cor desconhecida "$tokenKenney" no arquivo $nomeArquivo.',
      );
    }
    return cor;
  }

  static void _inserirUnico(
    Map<String, String> destino,
    String chave,
    String caminho,
    String nomeArquivo,
  ) {
    if (destino.containsKey(chave)) {
      throw FormatException(
        'Identificador duplicado "$chave" para $nomeArquivo.',
      );
    }
    destino[chave] = caminho;
  }

  static void _validarGrupoColorido(
    String nomeEnum,
    Map<String, Map<String, String>> grupo,
  ) {
    if (grupo.isEmpty) {
      throw FormatException('Nenhuma variante encontrada para $nomeEnum.');
    }
    for (final entry in grupo.entries) {
      for (final cor in _cores) {
        if (!entry.value.containsKey(cor.enumName)) {
          throw FormatException(
            '$nomeEnum.${entry.key} sem arquivo para cor ${cor.enumName}.',
          );
        }
      }
    }
  }

  static Map<String, Map<String, String>> _ordenarMapaColorido(
    Map<String, Map<String, String>> origem,
  ) {
    final chaves = origem.keys.toList()..sort();
    return <String, Map<String, String>>{
      for (final chave in chaves)
        chave: <String, String>{
          for (final cor in _cores) cor.enumName: origem[chave]![cor.enumName]!,
        },
    };
  }

  static Map<String, String> _ordenarMapaSimples(Map<String, String> origem) {
    final chaves = origem.keys.toList()..sort();
    return <String, String>{for (final chave in chaves) chave: origem[chave]!};
  }
}

String _paraCamelCase(String bruto) {
  final partes = bruto
      .split('_')
      .where((p) => p.isNotEmpty)
      .toList(growable: false);
  if (partes.isEmpty) {
    throw FormatException('Nome de variante invalido: "$bruto".');
  }
  final buffer = StringBuffer(partes.first.toLowerCase());
  for (var i = 1; i < partes.length; i++) {
    final parte = partes[i].toLowerCase();
    buffer.write(parte[0].toUpperCase());
    buffer.write(parte.substring(1));
  }
  return buffer.toString();
}

String _gerarCodigoDart(_CatalogoPartes catalogo) {
  final out = StringBuffer()
    ..writeln('// GERADO, não edite.')
    ..writeln(
      '// Fonte: $_diretorioAssets/ (gerado por tool/gerar_partes.dart).',
    )
    ..writeln('//')
    ..writeln('// Contagem de partes:')
    ..writeln(
      '// - CorpoMonstro: ${catalogo.corpos.length} '
      '(${catalogo.corpos.length * _cores.length} arquivos, '
      '${_cores.length} cores)',
    )
    ..writeln('// - CorMonstro: ${_cores.length}')
    ..writeln(
      '// - OlhosMonstro: ${catalogo.olhos.length} '
      '(${catalogo.olhos.length} arquivos)',
    )
    ..writeln(
      '// - BocaMonstro: ${catalogo.bocas.length} '
      '(${catalogo.bocas.length} arquivos)',
    )
    ..writeln(
      '// - BracosMonstro: ${catalogo.bracos.length} '
      '(${catalogo.bracos.length * _cores.length} arquivos, '
      '${_cores.length} cores)',
    )
    ..writeln(
      '// - PernasMonstro: ${catalogo.pernas.length} '
      '(${catalogo.pernas.length * _cores.length} arquivos, '
      '${_cores.length} cores)',
    )
    ..writeln(
      '// - ChifresMonstro: ${catalogo.chifres.length} + nenhum '
      '(${catalogo.chifres.length * _cores.length} arquivos, '
      '${_cores.length} cores)',
    )
    ..writeln('// - Total de arquivos PNG: ${catalogo.totalArquivos}')
    ..writeln();

  _escreverEnumCor(out);
  _escreverEnumColorido(
    out,
    nome: 'CorpoMonstro',
    doc: 'Formas de corpo disponiveis para os monstros.',
    variantes: catalogo.corpos,
    incluirNenhum: false,
  );
  _escreverEnumSimples(
    out,
    nome: 'OlhosMonstro',
    doc: 'Variantes de olhos disponiveis para os monstros.',
    variantes: catalogo.olhos,
  );
  _escreverEnumSimples(
    out,
    nome: 'BocaMonstro',
    doc: 'Variantes de boca disponiveis para os monstros.',
    variantes: catalogo.bocas,
  );
  _escreverEnumColorido(
    out,
    nome: 'BracosMonstro',
    doc: 'Variantes de bracos disponiveis para os monstros.',
    variantes: catalogo.bracos,
    incluirNenhum: false,
  );
  _escreverEnumColorido(
    out,
    nome: 'PernasMonstro',
    doc: 'Variantes de pernas disponiveis para os monstros.',
    variantes: catalogo.pernas,
    incluirNenhum: false,
  );
  _escreverEnumColorido(
    out,
    nome: 'ChifresMonstro',
    doc: 'Chifres e ornamentos de cabeca disponiveis para os monstros.',
    variantes: catalogo.chifres,
    incluirNenhum: true,
    ultimoBloco: true,
  );

  return out.toString();
}

void _escreverEnumCor(StringBuffer out) {
  out
    ..writeln('/// Cores disponiveis para as partes coloridas dos monstros.')
    ..writeln('enum CorMonstro {');

  for (var i = 0; i < _cores.length; i++) {
    final cor = _cores[i];
    if (cor.doc != null) {
      if (i > 0) out.writeln();
      out.writeln('  /// ${cor.doc}');
    }
    final sufixo = i == _cores.length - 1 ? ';' : ',';
    out.writeln("  ${cor.enumName}('${cor.tokenKenney}')$sufixo");
  }

  out
    ..writeln()
    ..writeln('  const CorMonstro(this.codigoArquivo);')
    ..writeln()
    ..writeln('  /// Sufixo/token de cor usado nos nomes de arquivo do Kenney.')
    ..writeln('  final String codigoArquivo;')
    ..writeln('}')
    ..writeln();
}

void _escreverEnumColorido(
  StringBuffer out, {
  required String nome,
  required String doc,
  required Map<String, Map<String, String>> variantes,
  required bool incluirNenhum,
  bool ultimoBloco = false,
}) {
  out
    ..writeln('/// $doc')
    ..writeln('enum $nome {');

  final entradas = <MapEntry<String, Map<String, String>>>[
    if (incluirNenhum) const MapEntry('nenhum', <String, String>{}),
    ...variantes.entries,
  ];

  for (var i = 0; i < entradas.length; i++) {
    final entrada = entradas[i];
    final ehUltima = i == entradas.length - 1;
    final sufixo = ehUltima ? ';' : ',';
    if (entrada.value.isEmpty) {
      out.writeln('  ${entrada.key}(<CorMonstro, String>{})$sufixo');
      continue;
    }
    out.writeln('  ${entrada.key}({');
    for (final corEntry in entrada.value.entries) {
      out.writeln("    CorMonstro.${corEntry.key}: '${corEntry.value}',");
    }
    out.writeln('  })$sufixo');
  }

  out
    ..writeln()
    ..writeln('  const $nome(this.caminhos);')
    ..writeln()
    ..writeln('  /// Caminhos de asset indexados por [CorMonstro].')
    ..writeln('  final Map<CorMonstro, String> caminhos;')
    ..writeln();

  if (incluirNenhum) {
    out
      ..writeln(
        '  /// Caminho do asset para [cor], ou `null` para [$nome.nenhum].',
      )
      ..writeln('  String? caminho(CorMonstro cor) => caminhos[cor];');
  } else {
    out
      ..writeln('  /// Caminho do asset para a [cor] informada.')
      ..writeln('  String caminho(CorMonstro cor) => caminhos[cor]!;');
  }

  out.writeln('}');
  if (!ultimoBloco) {
    out.writeln();
  }
}

void _escreverEnumSimples(
  StringBuffer out, {
  required String nome,
  required String doc,
  required Map<String, String> variantes,
}) {
  out
    ..writeln('/// $doc')
    ..writeln('enum $nome {');

  final entradas = variantes.entries.toList(growable: false);
  for (var i = 0; i < entradas.length; i++) {
    final entrada = entradas[i];
    final sufixo = i == entradas.length - 1 ? ';' : ',';
    out.writeln("  ${entrada.key}('${entrada.value}')$sufixo");
  }

  out
    ..writeln()
    ..writeln('  const $nome(this.caminho);')
    ..writeln()
    ..writeln('  /// Caminho do asset em `assets/monstros/`.')
    ..writeln('  final String caminho;')
    ..writeln('}')
    ..writeln();
}
