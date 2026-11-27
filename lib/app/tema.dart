// GERADO, não edite. Rode: node tool/gerar_tema.mjs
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

/// Matizes de jogo derivados de `tool/stud_tokens/tokens.json`.
abstract final class Matizes {
  static const sky = Matiz(
    top: Color(0xFF66DCFF),
    base: Color(0xFF22B0FF),
    bottom: Color(0xFF0A86EF),
    edge: Color(0xFF0B2F78),
    shade: Color(0xFF0A5BC2),
  );

  static const green = Matiz(
    top: Color(0xFFB5FF5A),
    base: Color(0xFF55E02B),
    bottom: Color(0xFF27B814),
    edge: Color(0xFF0D5A1A),
    shade: Color(0xFF1A8A12),
  );

  static const red = Matiz(
    top: Color(0xFFFF8087),
    base: Color(0xFFFF4655),
    bottom: Color(0xFFD41A30),
    edge: Color(0xFF6E0A1E),
    shade: Color(0xFFA8112A),
  );

  static const gold = Matiz(
    top: Color(0xFFFFF06A),
    base: Color(0xFFFFC21A),
    bottom: Color(0xFFFF9D00),
    edge: Color(0xFF7A3F00),
    shade: Color(0xFFD98100),
  );

  static const purple = Matiz(
    top: Color(0xFFD0A6FF),
    base: Color(0xFF9B5CFF),
    bottom: Color(0xFF6F35E0),
    edge: Color(0xFF2F0F6B),
    shade: Color(0xFF5427B8),
  );

  static const pink = Matiz(
    top: Color(0xFFFFA6D6),
    base: Color(0xFFFF5FA8),
    bottom: Color(0xFFE03A86),
    edge: Color(0xFF6E0F45),
    shade: Color(0xFFB82A6B),
  );

  static const orange = Matiz(
    top: Color(0xFFFFC070),
    base: Color(0xFFFF8A1F),
    bottom: Color(0xFFEE6A00),
    edge: Color(0xFF7A2D00),
    shade: Color(0xFFC25200),
  );

  static const navy = Matiz(
    top: Color(0xFF4B64C2),
    base: Color(0xFF364C9E),
    bottom: Color(0xFF24347A),
    edge: Color(0xFF0A1440),
    shade: Color(0xFF1B2860),
  );

  static const cloud = Matiz(
    top: Color(0xFFFFFFFF),
    base: Color(0xFFE4EEFC),
    bottom: Color(0xFFBFD2EE),
    edge: Color(0xFF2D4380),
    shade: Color(0xFF98B0D8),
  );

  /// Derivado de `cloud` e `paper-4` para `Chunk` desabilitado.
  static const desabilitado = Matiz(
    top: Color(0xFFEAEDF0),
    base: Color(0xFFD0D5DB),
    bottom: Color(0xFFAEB6C2),
    edge: Color(0xFF606A85),
    shade: Color(0xFF969EB0),
  );
}

/// Superfícies, tintas e sobreposições translúcidas do Stud UI.
abstract final class Papel {
  static const Color paper = Color(0xFFFFFFFF);
  static const Color paper2 = Color(0xFFEEF6FF);
  static const Color paper3 = Color(0xFFD7E8FB);
  static const Color paper4 = Color(0xFFB9D3F2);
  static const Color tinta = Color(0xFF0E1B4A);
  static const Color tinta2 = Color(0xFF3A4D86);
  static const Color tinta3 = Color(0xFF6579AD);
  static const Color branco = Color(0xFFFFFFFF);
  static const Color scrim = Color(0x9E0A1440); // 62%
  static const Color hud = Color(0xB30A1440); // 70%
}

/// Cores específicas de Masmorra Viva (sem preto puro).
abstract final class CoresJogo {
  static const Color noiteTopo = Color(0xFF2B3290);
  static const Color noiteBase = Color(0xFF0A1440);
  static const Color tinta = Color(0xFF0E1B4A);
  static const Color branco = Color(0xFFFFFFFF);
  static const Color brilhoTopo = Color(0x59FFFFFF);
  static const Color sombraBase = Color(0x380A1440);
  static const Color sombraDifusa = Color(0x3D0A1440);
  static const Color pontoFundo = Color(0x0DFFFFFF);

  // Rock and dust of earth impacts and fainting puffs in the combat arena.
  static const Color terraBase = Color(0xFF9A6A3E);
  static const Color terraTopo = Color(0xFFC79563);
  static const Color terraBorda = Color(0xFF4E321C);
  static const Color poeira = Color(0xFFE6D6BA);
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
  static const comum = CorRaridade(
    base: Color(0xFFB9C9E6),
    edge: Color(0xFF4A5F8F),
    glow: Color(0xFFDBE6F7),
    rotulo: 'Comum',
    matiz: Matizes.cloud,
  );

  static const incomum = CorRaridade(
    base: Color(0xFF55E02B),
    edge: Color(0xFF0D5A1A),
    glow: Color(0xFFB5FF5A),
    rotulo: 'Incomum',
    matiz: Matizes.green,
  );

  static const raro = CorRaridade(
    base: Color(0xFF22B0FF),
    edge: Color(0xFF0B2F78),
    glow: Color(0xFF8FE2FF),
    rotulo: 'Raro',
    matiz: Matizes.sky,
  );

  static const epico = CorRaridade(
    base: Color(0xFFB06BFF),
    edge: Color(0xFF2F0F6B),
    glow: Color(0xFFD9B8FF),
    rotulo: 'Épico',
    matiz: Matizes.purple,
  );

  static const lendario = CorRaridade(
    base: Color(0xFFFFC21A),
    edge: Color(0xFF7A3F00),
    glow: Color(0xFFFFF06A),
    rotulo: 'Lendário',
    matiz: Matizes.gold,
  );
}

/// Raios de borda do Stud UI.
abstract final class Raios {
  static const double xs = 6.0;
  static const double sm = 10.0;
  static const double md = 14.0;
  static const double lg = 18.0;
  static const double xl = 24.0;
  static const double pill = 999.0;
}

/// Espessuras de contorno do Stud UI.
abstract final class Contornos {
  static const double sm = 2.0;
  static const double md = 3.0;
  static const double lg = 4.0;
  static const double xl = 5.0;
}

/// Alturas de lip rígido (sombra sem blur) do Stud UI.
abstract final class Lip {
  static const double sm = 3.0;
  static const double md = 5.0;
  static const double lg = 7.0;
}

/// Escala de espaçamento e alvo mínimo de toque.
abstract final class Espaco {
  static const double s1 = 4.0;
  static const double s2 = 8.0;
  static const double s3 = 12.0;
  static const double s4 = 16.0;
  static const double s5 = 20.0;
  static const double s6 = 24.0;
  static const double s8 = 32.0;
  static const double s10 = 40.0;
  static const double s12 = 48.0;
  static const double tapMin = 44.0;
  static const double toqueMin = 48.0;
}

/// Famílias tipográficas embutidas em `assets/fonts/`.
abstract final class Fontes {
  static const String display = 'Fredoka';
  static const String texto = 'Figtree';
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
    // As transições do Android pintam `colorScheme.surface` (papel claro)
    // atrás das telas e piscam branco; usa a cor da noite no lugar. Sem
    // entrada, o iOS mantém a transição Cupertino padrão.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(
          fallbackColor: CoresJogo.noiteBase,
        ),
        TargetPlatform.macOS: ZoomPageTransitionsBuilder(
          backgroundColor: CoresJogo.noiteBase,
        ),
        TargetPlatform.windows: ZoomPageTransitionsBuilder(
          backgroundColor: CoresJogo.noiteBase,
        ),
        TargetPlatform.linux: ZoomPageTransitionsBuilder(
          backgroundColor: CoresJogo.noiteBase,
        ),
      },
    ),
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
