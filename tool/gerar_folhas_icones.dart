// Gera as folhas de ícones (UI e itens) em `docs/icones/` a partir dos rascunhos SVG
// de `docs/icones/rascunhos/`. Rode com `dart run tool/gerar_folhas_icones.dart`.
import 'dart:io';

const _origem = 'docs/icones/rascunhos';
const _saida = 'docs/icones';

const _tinta = '#0E1B4A';
const _fundo = '#FFFFFF';
const _celula = '#EEF2FB';
const _subtitulo = '#5B6690';

const _tamanhoIcone = 64;
const _larguraCelula = 120;
const _alturaCelula = 116;
const _colunas = 5;
const _margem = 32;

/// Grupos da interface: ações, salas, recursos e navegação.
const _gruposUi = <(String, List<String>)>[
  ('Ações de combate', ['atacar', 'defender', 'feitico', 'item']),
  ('Salas do mapa', ['combate', 'evento', 'bau', 'fogueira', 'chefe']),
  ('Recursos e status', ['ouro', 'vida', 'criatividade', 'isca', 'd20']),
  (
    'Menus e navegação',
    ['mochila', 'codex', 'engrenagem', 'caneca', 'cadeado'],
  ),
];

/// Grupos de itens, na mesma divisão por slot do Bestiário (`tela_codex.dart`).
const _gruposItens = <(String, List<String>)>[
  ('Arma', ['espada', 'machado', 'cajado', 'adaga']),
  ('Armadura', ['armadura', 'escudo', 'capa', 'chapeu']),
  ('Amuleto', ['amuleto', 'anel', 'colar', 'meia']),
  ('Consumível da partida', ['isca']),
];

void main() {
  final declarados = _nomesDoEnum();
  final usados = {
    for (final (_, nomes) in [..._gruposUi, ..._gruposItens]) ...nomes,
  };
  final faltando = declarados.difference(usados);
  if (faltando.isNotEmpty) {
    stderr.writeln('Ícones de NomeIcone fora das folhas: $faltando');
    exit(1);
  }

  Directory(_saida).createSync(recursive: true);
  _escrever('folha_ui.svg', 'Monstrora: ícones da interface', _gruposUi);
  _escrever('folha_itens.svg', 'Monstrora: ícones de itens', _gruposItens);
}

Set<String> _nomesDoEnum() {
  final fonte = File('lib/ui/kit/icone.dart').readAsStringSync();
  return RegExp(
    r"^\s+(\w+)\('assets/icones/",
    multiLine: true,
  ).allMatches(fonte).map((m) => m.group(1)!).toSet();
}

void _escrever(
  String arquivo,
  String titulo,
  List<(String, List<String>)> grupos,
) {
  final largura = _margem * 2 + _colunas * _larguraCelula;
  final corpo = StringBuffer();
  var y = _margem + 34;
  corpo.writeln(
    '<text x="$_margem" y="$y" font-size="26" font-weight="700" fill="$_tinta">${_esc(titulo)}</text>',
  );
  y += 20;

  for (final (grupo, nomes) in grupos) {
    y += 30;
    corpo.writeln(
      '<text x="$_margem" y="$y" font-size="16" font-weight="700" fill="$_subtitulo">${_esc(grupo.toUpperCase())}</text>',
    );
    y += 12;
    for (var i = 0; i < nomes.length; i++) {
      final coluna = i % _colunas;
      if (i > 0 && coluna == 0) y += _alturaCelula + 8;
      final x = _margem + coluna * _larguraCelula;
      corpo
        ..writeln(
          '<rect x="${x + 4}" y="$y" width="${_larguraCelula - 8}" height="$_alturaCelula" rx="14" fill="$_celula"/>',
        )
        ..writeln(
          _aninhar(nomes[i], x + (_larguraCelula - _tamanhoIcone) ~/ 2, y + 14),
        )
        ..writeln(
          '<text x="${x + _larguraCelula ~/ 2}" y="${y + _alturaCelula - 14}" font-size="14" text-anchor="middle" fill="$_tinta">${nomes[i]}</text>',
        );
    }
    y += _alturaCelula;
  }
  final altura = y + _margem;

  File('$_saida/$arquivo').writeAsStringSync(
    '<svg xmlns="http://www.w3.org/2000/svg" width="$largura" height="$altura" '
    'viewBox="0 0 $largura $altura" font-family="Fredoka, Figtree, sans-serif">\n'
    '<style>@font-face{font-family:Fredoka;font-weight:700;'
    'src:url(../../assets/fonts/Fredoka-SemiBold.ttf)}'
    '@font-face{font-family:Fredoka;font-weight:400;'
    'src:url(../../assets/fonts/Fredoka-Medium.ttf)}</style>\n'
    '<rect width="$largura" height="$altura" fill="$_fundo"/>\n'
    '$corpo</svg>\n',
  );
  stdout.writeln('$_saida/$arquivo');
}

String _aninhar(String nome, int x, int y) {
  final svg = File('$_origem/$nome.svg').readAsStringSync();
  final inicio = svg.indexOf('>', svg.indexOf('<svg')) + 1;
  final fim = svg.lastIndexOf('</svg>');
  return '<svg x="$x" y="$y" width="$_tamanhoIcone" height="$_tamanhoIcone" '
      'viewBox="0 0 64 64">${svg.substring(inicio, fim)}</svg>';
}

String _esc(String texto) =>
    texto.replaceAll('&', '&amp;').replaceAll('<', '&lt;');
