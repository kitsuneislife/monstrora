import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const raiz = path.resolve(__dirname, '..');

const caminhoTokens = path.join(raiz, 'tool', 'stud_tokens', 'tokens.json');
const caminhoTema = path.join(raiz, 'lib', 'app', 'tema.dart');

function parseHex(hex) {
  const limpo = hex.trim().replace(/^#/, '');
  if (!/^[0-9a-fA-F]{6}$/.test(limpo)) {
    throw new Error(`Cor hexadecimal inválida: ${hex}`);
  }
  const r = Number.parseInt(limpo.slice(0, 2), 16);
  const g = Number.parseInt(limpo.slice(2, 4), 16);
  const b = Number.parseInt(limpo.slice(4, 6), 16);
  return { r, g, b };
}

function rgbParaHex({ r, g, b }) {
  const byte = (v) =>
    Math.max(0, Math.min(255, Math.round(v)))
      .toString(16)
      .toUpperCase()
      .padStart(2, '0');
  return `${byte(r)}${byte(g)}${byte(b)}`;
}

function formatarCorDart(hex, alfa = 1) {
  const rgb = parseHex(hex);
  const hexRgb = rgbParaHex(rgb);
  if (hexRgb === '000000') {
    throw new Error(`Cor preta pura proibida no tema: ${hex}`);
  }
  const byteAlfa = Math.max(0, Math.min(255, Math.round(alfa * 255)))
    .toString(16)
    .toUpperCase()
    .padStart(2, '0');
  return `Color(0x${byteAlfa}${hexRgb})`;
}

function misturarHex(hexA, hexB, pesoB) {
  const a = parseHex(hexA);
  const b = parseHex(hexB);
  const pesoA = 1 - pesoB;
  return `#${rgbParaHex({
    r: a.r * pesoA + b.r * pesoB,
    g: a.g * pesoA + b.g * pesoB,
    b: a.b * pesoA + b.b * pesoB,
  })}`;
}

function rgbParaHsl({ r, g, b }) {
  const rn = r / 255;
  const gn = g / 255;
  const bn = b / 255;
  const max = Math.max(rn, gn, bn);
  const min = Math.min(rn, gn, bn);
  const l = (max + min) / 2;
  if (max === min) {
    return { h: 0, s: 0, l };
  }
  const d = max - min;
  const s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
  let h;
  if (max === rn) {
    h = (gn - bn) / d + (gn < bn ? 6 : 0);
  } else if (max === gn) {
    h = (bn - rn) / d + 2;
  } else {
    h = (rn - gn) / d + 4;
  }
  return { h: h / 6, s, l };
}

function hslParaRgb({ h, s, l }) {
  if (s === 0) {
    const v = l * 255;
    return { r: v, g: v, b: v };
  }
  const hue2rgb = (p, q, t) => {
    let tn = t;
    if (tn < 0) tn += 1;
    if (tn > 1) tn -= 1;
    if (tn < 1 / 6) return p + (q - p) * 6 * tn;
    if (tn < 1 / 2) return q;
    if (tn < 2 / 3) return p + (q - p) * (2 / 3 - tn) * 6;
    return p;
  };
  const q = l < 0.5 ? l * (1 + s) : l + s - l * s;
  const p = 2 * l - q;
  return {
    r: hue2rgb(p, q, h + 1 / 3) * 255,
    g: hue2rgb(p, q, h) * 255,
    b: hue2rgb(p, q, h - 1 / 3) * 255,
  };
}

function dessaturar(hex, saturacaoMax) {
  const hsl = rgbParaHsl(parseHex(hex));
  const rgb = hslParaRgb({
    h: hsl.h,
    s: Math.min(hsl.s, saturacaoMax),
    l: hsl.l,
  });
  return `#${rgbParaHex(rgb)}`;
}

function formatarDouble(valor) {
  const num = Number(valor);
  if (!Number.isFinite(num)) {
    throw new Error(`Número inválido nos tokens: ${valor}`);
  }
  return Number.isInteger(num) ? `${num}.0` : `${num}`;
}

function extrairAlfaUsage(usage) {
  if (typeof usage !== 'string') return 1;
  const match = usage.match(/\(a\s+(\d+)\s*%\)/i);
  if (!match) return 1;
  return Number.parseInt(match[1], 10) / 100;
}

function montarMatiz(nome, matiz, indent = '  ') {
  return [
    `${indent}static const ${nome} = Matiz(`,
    `${indent}  top: ${formatarCorDart(matiz.top)},`,
    `${indent}  base: ${formatarCorDart(matiz.base)},`,
    `${indent}  bottom: ${formatarCorDart(matiz.bottom)},`,
    `${indent}  edge: ${formatarCorDart(matiz.edge)},`,
    `${indent}  shade: ${formatarCorDart(matiz.shade)},`,
    `${indent});`,
  ].join('\n');
}

function gerarTema(tokens) {
  const { hues, surface, tones, rarity, fonts, space, radius, stroke, drop } =
    tokens;

  const cloud = hues.cloud;
  const paper3 = surface['paper-3'].value;
  const paper4 = surface['paper-4'].value;
  const ink3 = surface['ink-3'].value;
  const desabilitado = {
    top: dessaturar(misturarHex(cloud.base, paper3, 0.5), 0.14),
    base: dessaturar(paper4, 0.14),
    bottom: dessaturar(cloud.shade, 0.14),
    edge: dessaturar(misturarHex(cloud.edge, ink3, 0.55), 0.16),
    shade: dessaturar(misturarHex(cloud.shade, ink3, 0.45), 0.14),
  };

  const nomesHues = Object.keys(hues);
  const matizesEntries = nomesHues
    .map((nome) => montarMatiz(nome, hues[nome]))
    .join('\n\n');

  const mapaPapel = [
    ['paper', surface.paper],
    ['paper2', surface['paper-2']],
    ['paper3', surface['paper-3']],
    ['paper4', surface['paper-4']],
    ['tinta', surface.ink],
    ['tinta2', surface['ink-2']],
    ['tinta3', surface['ink-3']],
    ['branco', surface.white],
    ['scrim', surface.scrim],
    ['hud', surface.hud],
  ];

  const papelEntries = mapaPapel
    .map(([campo, token]) => {
      const alfa = extrairAlfaUsage(token.usage);
      const comentario =
        alfa < 1 ? ` // ${Math.round(alfa * 100)}%` : '';
      return `  static const Color ${campo} = ${formatarCorDart(token.value, alfa)};${comentario}`;
    })
    .join('\n');

  const noiteTopoHex = tones.night.card;
  const noiteBaseHex = hues.navy.edge;
  const tintaHex = surface.ink.value;
  const brancoHex = surface.white.value;

  const coresJogoEntries = [
    `  static const Color noiteTopo = ${formatarCorDart(noiteTopoHex)};`,
    `  static const Color noiteBase = ${formatarCorDart(noiteBaseHex)};`,
    `  static const Color tinta = ${formatarCorDart(tintaHex)};`,
    `  static const Color branco = ${formatarCorDart(brancoHex)};`,
    `  static const Color brilhoTopo = ${formatarCorDart(brancoHex, 0.35)};`,
    `  static const Color sombraBase = ${formatarCorDart(noiteBaseHex, 0.22)};`,
    `  static const Color sombraDifusa = ${formatarCorDart(noiteBaseHex, 0.24)};`,
    `  static const Color pontoFundo = ${formatarCorDart(brancoHex, 0.05)};`,
  ].join('\n');

  const mapaRaridades = [
    ['comum', rarity.common, 'Matizes.cloud'],
    ['incomum', rarity.uncommon, 'Matizes.green'],
    ['raro', rarity.rare, 'Matizes.sky'],
    ['epico', rarity.epic, 'Matizes.purple'],
    ['lendario', rarity.legendary, 'Matizes.gold'],
  ];

  const raridadesEntries = mapaRaridades
    .map(([campo, r, matizRef]) =>
      [
        `  static const ${campo} = CorRaridade(`,
        `    base: ${formatarCorDart(r.base)},`,
        `    edge: ${formatarCorDart(r.edge)},`,
        `    glow: ${formatarCorDart(r.glow)},`,
        `    rotulo: '${r.label}',`,
        `    matiz: ${matizRef},`,
        `  );`,
      ].join('\n'),
    )
    .join('\n\n');

  const raiosEntries = Object.entries(radius)
    .map(([k, v]) => `  static const double ${k} = ${formatarDouble(v)};`)
    .join('\n');

  const contornosEntries = Object.entries(stroke)
    .map(([k, v]) => `  static const double ${k} = ${formatarDouble(v)};`)
    .join('\n');

  const lipEntries = Object.entries(drop)
    .map(([k, v]) => `  static const double ${k} = ${formatarDouble(v)};`)
    .join('\n');

  const espacoEntries = [
    ...Object.entries(space).map(([k, v]) => {
      const nome = k === 'tap-min' ? 'tapMin' : `s${k}`;
      return `  static const double ${nome} = ${formatarDouble(v)};`;
    }),
    '  static const double toqueMin = 48.0;',
  ].join('\n');

  return `// GERADO, não edite. Rode: node tool/gerar_tema.mjs
import 'package:material_ui/material_ui.dart';

/// Paleta de cinco tons para botões e superfícies no estilo Stud UI.
class Matiz {
  const Matiz({
    required this.top,
    required this.base,
    required this.bottom,
    required this.edge,
    required this.shade,
  });

  final Color top;
  final Color base;
  final Color bottom;
  final Color edge;
  final Color shade;
}

/// Matizes de jogo derivados de \`tool/stud_tokens/tokens.json\`.
abstract final class Matizes {
${matizesEntries}

  /// Derivado de \`cloud\` e \`paper-4\` para \`Chunk\` desabilitado.
${montarMatiz('desabilitado', desabilitado, '  ')}
}

/// Superfícies, tintas e sobreposições translúcidas do Stud UI.
abstract final class Papel {
${papelEntries}
}

/// Cores específicas de Masmorra Viva (sem preto puro).
abstract final class CoresJogo {
${coresJogoEntries}
}

/// Paleta visual e rótulo em PT-BR associados a uma raridade de item.
class CorRaridade {
  const CorRaridade({
    required this.base,
    required this.edge,
    required this.glow,
    required this.rotulo,
    required this.matiz,
  });

  final Color base;
  final Color edge;
  final Color glow;
  final String rotulo;
  final Matiz matiz;
}

/// Cores de borda, brilho e matiz para as 5 raridades do jogo.
abstract final class Raridades {
${raridadesEntries}
}

/// Raios de borda do Stud UI.
abstract final class Raios {
${raiosEntries}
}

/// Espessuras de contorno do Stud UI.
abstract final class Contornos {
${contornosEntries}
}

/// Alturas de lip rígido (sombra sem blur) do Stud UI.
abstract final class Lip {
${lipEntries}
}

/// Escala de espaçamento e alvo mínimo de toque.
abstract final class Espaco {
${espacoEntries}
}

/// Famílias tipográficas embutidas em \`assets/fonts/\`.
abstract final class Fontes {
  static const String display = '${fonts.display.web}';
  static const String texto = '${fonts.text.web}';
}

/// Tema base do app com Figtree, fundo noturno e zero preto puro.
ThemeData criarTemaMasmorra() {
  final esquema = ColorScheme(
    brightness: Brightness.light,
    primary: Matizes.sky.base,
    onPrimary: CoresJogo.branco,
    primaryContainer: Papel.paper2,
    onPrimaryContainer: CoresJogo.tinta,
    secondary: Matizes.purple.base,
    onSecondary: CoresJogo.branco,
    secondaryContainer: Papel.paper3,
    onSecondaryContainer: CoresJogo.tinta,
    tertiary: Matizes.gold.base,
    onTertiary: CoresJogo.tinta,
    error: Matizes.red.base,
    onError: CoresJogo.branco,
    surface: Papel.paper,
    onSurface: CoresJogo.tinta,
    onSurfaceVariant: Papel.tinta2,
    surfaceContainerLowest: Papel.paper,
    surfaceContainerLow: Papel.paper2,
    surfaceContainer: Papel.paper2,
    surfaceContainerHigh: Papel.paper3,
    surfaceContainerHighest: Papel.paper4,
    outline: Matizes.navy.edge,
    outlineVariant: Papel.paper4,
    shadow: CoresJogo.sombraDifusa,
    scrim: Papel.scrim,
    inverseSurface: CoresJogo.noiteBase,
    onInverseSurface: CoresJogo.branco,
    inversePrimary: Matizes.sky.top,
    surfaceTint: CoresJogo.branco,
  );

  final baseTipografia = Typography.material2021(colorScheme: esquema);
  final tipografia = baseTipografia.black.apply(
    fontFamily: Fontes.texto,
    bodyColor: CoresJogo.tinta,
    displayColor: CoresJogo.tinta,
    decorationColor: CoresJogo.tinta,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    typography: baseTipografia,
    fontFamily: Fontes.texto,
    textTheme: tipografia,
    primaryTextTheme: tipografia,
    scaffoldBackgroundColor: CoresJogo.noiteBase,
    canvasColor: CoresJogo.noiteBase,
    cardColor: Papel.paper,
    dividerColor: Papel.paper4,
    secondaryHeaderColor: Papel.paper2,
    shadowColor: CoresJogo.sombraDifusa,
    focusColor: CoresJogo.brilhoTopo,
    hoverColor: CoresJogo.pontoFundo,
    highlightColor: CoresJogo.brilhoTopo,
    splashColor: CoresJogo.brilhoTopo,
    disabledColor: Matizes.desabilitado.edge,
    hintColor: Papel.tinta3,
    unselectedWidgetColor: Papel.tinta2,
    primaryColorDark: Matizes.navy.edge,
    primaryColorLight: Matizes.sky.top,
    iconTheme: const IconThemeData(color: CoresJogo.tinta),
    primaryIconTheme: const IconThemeData(color: CoresJogo.branco),
  );
}
`;
}

const tokensBruto = fs.readFileSync(caminhoTokens, 'utf8');
const tokens = JSON.parse(tokensBruto);
const conteudo = gerarTema(tokens);
fs.mkdirSync(path.dirname(caminhoTema), { recursive: true });
fs.writeFileSync(caminhoTema, conteudo, 'utf8');
