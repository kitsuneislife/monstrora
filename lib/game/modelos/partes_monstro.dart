// GERADO, não edite.
// Fonte: assets/monstros/ (gerado por tool/gerar_partes.dart).
//
// Contagem de partes:
// - CorpoMonstro: 6 (36 arquivos, 6 cores)
// - CorMonstro: 6
// - OlhosMonstro: 17 (17 arquivos)
// - BocaMonstro: 14 (14 arquivos)
// - BracosMonstro: 5 (30 arquivos, 6 cores)
// - PernasMonstro: 5 (30 arquivos, 6 cores)
// - ChifresMonstro: 6 + nenhum (36 arquivos, 6 cores)
// - Total de arquivos PNG: 163

/// Cores disponiveis para as partes coloridas dos monstros.
enum CorMonstro {
  verde('green'),
  azul('blue'),
  vermelho('red'),
  amarelo('yellow'),

  /// No pacote Kenney Monster Builder Pack, a 6a cor chama-se `dark`.
  roxo('dark'),
  branco('white');

  const CorMonstro(this.codigoArquivo);

  /// Sufixo/token de cor usado nos nomes de arquivo do Kenney.
  final String codigoArquivo;
}

/// Formas de corpo disponiveis para os monstros.
enum CorpoMonstro {
  a({
    CorMonstro.verde: 'assets/monstros/body_greenA.png',
    CorMonstro.azul: 'assets/monstros/body_blueA.png',
    CorMonstro.vermelho: 'assets/monstros/body_redA.png',
    CorMonstro.amarelo: 'assets/monstros/body_yellowA.png',
    CorMonstro.roxo: 'assets/monstros/body_darkA.png',
    CorMonstro.branco: 'assets/monstros/body_whiteA.png',
  }),
  b({
    CorMonstro.verde: 'assets/monstros/body_greenB.png',
    CorMonstro.azul: 'assets/monstros/body_blueB.png',
    CorMonstro.vermelho: 'assets/monstros/body_redB.png',
    CorMonstro.amarelo: 'assets/monstros/body_yellowB.png',
    CorMonstro.roxo: 'assets/monstros/body_darkB.png',
    CorMonstro.branco: 'assets/monstros/body_whiteB.png',
  }),
  c({
    CorMonstro.verde: 'assets/monstros/body_greenC.png',
    CorMonstro.azul: 'assets/monstros/body_blueC.png',
    CorMonstro.vermelho: 'assets/monstros/body_redC.png',
    CorMonstro.amarelo: 'assets/monstros/body_yellowC.png',
    CorMonstro.roxo: 'assets/monstros/body_darkC.png',
    CorMonstro.branco: 'assets/monstros/body_whiteC.png',
  }),
  d({
    CorMonstro.verde: 'assets/monstros/body_greenD.png',
    CorMonstro.azul: 'assets/monstros/body_blueD.png',
    CorMonstro.vermelho: 'assets/monstros/body_redD.png',
    CorMonstro.amarelo: 'assets/monstros/body_yellowD.png',
    CorMonstro.roxo: 'assets/monstros/body_darkD.png',
    CorMonstro.branco: 'assets/monstros/body_whiteD.png',
  }),
  e({
    CorMonstro.verde: 'assets/monstros/body_greenE.png',
    CorMonstro.azul: 'assets/monstros/body_blueE.png',
    CorMonstro.vermelho: 'assets/monstros/body_redE.png',
    CorMonstro.amarelo: 'assets/monstros/body_yellowE.png',
    CorMonstro.roxo: 'assets/monstros/body_darkE.png',
    CorMonstro.branco: 'assets/monstros/body_whiteE.png',
  }),
  f({
    CorMonstro.verde: 'assets/monstros/body_greenF.png',
    CorMonstro.azul: 'assets/monstros/body_blueF.png',
    CorMonstro.vermelho: 'assets/monstros/body_redF.png',
    CorMonstro.amarelo: 'assets/monstros/body_yellowF.png',
    CorMonstro.roxo: 'assets/monstros/body_darkF.png',
    CorMonstro.branco: 'assets/monstros/body_whiteF.png',
  });

  const CorpoMonstro(this.caminhos);

  /// Caminhos de asset indexados por [CorMonstro].
  final Map<CorMonstro, String> caminhos;

  /// Caminho do asset para a [cor] informada.
  String caminho(CorMonstro cor) => caminhos[cor]!;
}

/// Variantes de olhos disponiveis para os monstros.
enum OlhosMonstro {
  angryBlue('assets/monstros/eye_angry_blue.png'),
  angryGreen('assets/monstros/eye_angry_green.png'),
  angryRed('assets/monstros/eye_angry_red.png'),
  blue('assets/monstros/eye_blue.png'),
  closedFeminine('assets/monstros/eye_closed_feminine.png'),
  closedHappy('assets/monstros/eye_closed_happy.png'),
  cuteDark('assets/monstros/eye_cute_dark.png'),
  cuteLight('assets/monstros/eye_cute_light.png'),
  dead('assets/monstros/eye_dead.png'),
  human('assets/monstros/eye_human.png'),
  humanBlue('assets/monstros/eye_human_blue.png'),
  humanGreen('assets/monstros/eye_human_green.png'),
  humanRed('assets/monstros/eye_human_red.png'),
  psychoDark('assets/monstros/eye_psycho_dark.png'),
  psychoLight('assets/monstros/eye_psycho_light.png'),
  red('assets/monstros/eye_red.png'),
  yellow('assets/monstros/eye_yellow.png');

  const OlhosMonstro(this.caminho);

  /// Caminho do asset em `assets/monstros/`.
  final String caminho;
}

/// Variantes de boca disponiveis para os monstros.
enum BocaMonstro {
  a('assets/monstros/mouthA.png'),
  b('assets/monstros/mouthB.png'),
  c('assets/monstros/mouthC.png'),
  closedFangs('assets/monstros/mouth_closed_fangs.png'),
  closedHappy('assets/monstros/mouth_closed_happy.png'),
  closedSad('assets/monstros/mouth_closed_sad.png'),
  closedTeeth('assets/monstros/mouth_closed_teeth.png'),
  d('assets/monstros/mouthD.png'),
  e('assets/monstros/mouthE.png'),
  f('assets/monstros/mouthF.png'),
  g('assets/monstros/mouthG.png'),
  h('assets/monstros/mouthH.png'),
  i('assets/monstros/mouthI.png'),
  j('assets/monstros/mouthJ.png');

  const BocaMonstro(this.caminho);

  /// Caminho do asset em `assets/monstros/`.
  final String caminho;
}

/// Variantes de bracos disponiveis para os monstros.
enum BracosMonstro {
  a({
    CorMonstro.verde: 'assets/monstros/arm_greenA.png',
    CorMonstro.azul: 'assets/monstros/arm_blueA.png',
    CorMonstro.vermelho: 'assets/monstros/arm_redA.png',
    CorMonstro.amarelo: 'assets/monstros/arm_yellowA.png',
    CorMonstro.roxo: 'assets/monstros/arm_darkA.png',
    CorMonstro.branco: 'assets/monstros/arm_whiteA.png',
  }),
  b({
    CorMonstro.verde: 'assets/monstros/arm_greenB.png',
    CorMonstro.azul: 'assets/monstros/arm_blueB.png',
    CorMonstro.vermelho: 'assets/monstros/arm_redB.png',
    CorMonstro.amarelo: 'assets/monstros/arm_yellowB.png',
    CorMonstro.roxo: 'assets/monstros/arm_darkB.png',
    CorMonstro.branco: 'assets/monstros/arm_whiteB.png',
  }),
  c({
    CorMonstro.verde: 'assets/monstros/arm_greenC.png',
    CorMonstro.azul: 'assets/monstros/arm_blueC.png',
    CorMonstro.vermelho: 'assets/monstros/arm_redC.png',
    CorMonstro.amarelo: 'assets/monstros/arm_yellowC.png',
    CorMonstro.roxo: 'assets/monstros/arm_darkC.png',
    CorMonstro.branco: 'assets/monstros/arm_whiteC.png',
  }),
  d({
    CorMonstro.verde: 'assets/monstros/arm_greenD.png',
    CorMonstro.azul: 'assets/monstros/arm_blueD.png',
    CorMonstro.vermelho: 'assets/monstros/arm_redD.png',
    CorMonstro.amarelo: 'assets/monstros/arm_yellowD.png',
    CorMonstro.roxo: 'assets/monstros/arm_darkD.png',
    CorMonstro.branco: 'assets/monstros/arm_whiteD.png',
  }),
  e({
    CorMonstro.verde: 'assets/monstros/arm_greenE.png',
    CorMonstro.azul: 'assets/monstros/arm_blueE.png',
    CorMonstro.vermelho: 'assets/monstros/arm_redE.png',
    CorMonstro.amarelo: 'assets/monstros/arm_yellowE.png',
    CorMonstro.roxo: 'assets/monstros/arm_darkE.png',
    CorMonstro.branco: 'assets/monstros/arm_whiteE.png',
  });

  const BracosMonstro(this.caminhos);

  /// Caminhos de asset indexados por [CorMonstro].
  final Map<CorMonstro, String> caminhos;

  /// Caminho do asset para a [cor] informada.
  String caminho(CorMonstro cor) => caminhos[cor]!;
}

/// Variantes de pernas disponiveis para os monstros.
enum PernasMonstro {
  a({
    CorMonstro.verde: 'assets/monstros/leg_greenA.png',
    CorMonstro.azul: 'assets/monstros/leg_blueA.png',
    CorMonstro.vermelho: 'assets/monstros/leg_redA.png',
    CorMonstro.amarelo: 'assets/monstros/leg_yellowA.png',
    CorMonstro.roxo: 'assets/monstros/leg_darkA.png',
    CorMonstro.branco: 'assets/monstros/leg_whiteA.png',
  }),
  b({
    CorMonstro.verde: 'assets/monstros/leg_greenB.png',
    CorMonstro.azul: 'assets/monstros/leg_blueB.png',
    CorMonstro.vermelho: 'assets/monstros/leg_redB.png',
    CorMonstro.amarelo: 'assets/monstros/leg_yellowB.png',
    CorMonstro.roxo: 'assets/monstros/leg_darkB.png',
    CorMonstro.branco: 'assets/monstros/leg_whiteB.png',
  }),
  c({
    CorMonstro.verde: 'assets/monstros/leg_greenC.png',
    CorMonstro.azul: 'assets/monstros/leg_blueC.png',
    CorMonstro.vermelho: 'assets/monstros/leg_redC.png',
    CorMonstro.amarelo: 'assets/monstros/leg_yellowC.png',
    CorMonstro.roxo: 'assets/monstros/leg_darkC.png',
    CorMonstro.branco: 'assets/monstros/leg_whiteC.png',
  }),
  d({
    CorMonstro.verde: 'assets/monstros/leg_greenD.png',
    CorMonstro.azul: 'assets/monstros/leg_blueD.png',
    CorMonstro.vermelho: 'assets/monstros/leg_redD.png',
    CorMonstro.amarelo: 'assets/monstros/leg_yellowD.png',
    CorMonstro.roxo: 'assets/monstros/leg_darkD.png',
    CorMonstro.branco: 'assets/monstros/leg_whiteD.png',
  }),
  e({
    CorMonstro.verde: 'assets/monstros/leg_greenE.png',
    CorMonstro.azul: 'assets/monstros/leg_blueE.png',
    CorMonstro.vermelho: 'assets/monstros/leg_redE.png',
    CorMonstro.amarelo: 'assets/monstros/leg_yellowE.png',
    CorMonstro.roxo: 'assets/monstros/leg_darkE.png',
    CorMonstro.branco: 'assets/monstros/leg_whiteE.png',
  });

  const PernasMonstro(this.caminhos);

  /// Caminhos de asset indexados por [CorMonstro].
  final Map<CorMonstro, String> caminhos;

  /// Caminho do asset para a [cor] informada.
  String caminho(CorMonstro cor) => caminhos[cor]!;
}

/// Chifres e ornamentos de cabeca disponiveis para os monstros.
enum ChifresMonstro {
  nenhum(<CorMonstro, String>{}),
  antennaLarge({
    CorMonstro.verde: 'assets/monstros/detail_green_antenna_large.png',
    CorMonstro.azul: 'assets/monstros/detail_blue_antenna_large.png',
    CorMonstro.vermelho: 'assets/monstros/detail_red_antenna_large.png',
    CorMonstro.amarelo: 'assets/monstros/detail_yellow_antenna_large.png',
    CorMonstro.roxo: 'assets/monstros/detail_dark_antenna_large.png',
    CorMonstro.branco: 'assets/monstros/detail_white_antenna_large.png',
  }),
  antennaSmall({
    CorMonstro.verde: 'assets/monstros/detail_green_antenna_small.png',
    CorMonstro.azul: 'assets/monstros/detail_blue_antenna_small.png',
    CorMonstro.vermelho: 'assets/monstros/detail_red_antenna_small.png',
    CorMonstro.amarelo: 'assets/monstros/detail_yellow_antenna_small.png',
    CorMonstro.roxo: 'assets/monstros/detail_dark_antenna_small.png',
    CorMonstro.branco: 'assets/monstros/detail_white_antenna_small.png',
  }),
  ear({
    CorMonstro.verde: 'assets/monstros/detail_green_ear.png',
    CorMonstro.azul: 'assets/monstros/detail_blue_ear.png',
    CorMonstro.vermelho: 'assets/monstros/detail_red_ear.png',
    CorMonstro.amarelo: 'assets/monstros/detail_yellow_ear.png',
    CorMonstro.roxo: 'assets/monstros/detail_dark_ear.png',
    CorMonstro.branco: 'assets/monstros/detail_white_ear.png',
  }),
  earRound({
    CorMonstro.verde: 'assets/monstros/detail_green_ear_round.png',
    CorMonstro.azul: 'assets/monstros/detail_blue_ear_round.png',
    CorMonstro.vermelho: 'assets/monstros/detail_red_ear_round.png',
    CorMonstro.amarelo: 'assets/monstros/detail_yellow_ear_round.png',
    CorMonstro.roxo: 'assets/monstros/detail_dark_ear_round.png',
    CorMonstro.branco: 'assets/monstros/detail_white_ear_round.png',
  }),
  hornLarge({
    CorMonstro.verde: 'assets/monstros/detail_green_horn_large.png',
    CorMonstro.azul: 'assets/monstros/detail_blue_horn_large.png',
    CorMonstro.vermelho: 'assets/monstros/detail_red_horn_large.png',
    CorMonstro.amarelo: 'assets/monstros/detail_yellow_horn_large.png',
    CorMonstro.roxo: 'assets/monstros/detail_dark_horn_large.png',
    CorMonstro.branco: 'assets/monstros/detail_white_horn_large.png',
  }),
  hornSmall({
    CorMonstro.verde: 'assets/monstros/detail_green_horn_small.png',
    CorMonstro.azul: 'assets/monstros/detail_blue_horn_small.png',
    CorMonstro.vermelho: 'assets/monstros/detail_red_horn_small.png',
    CorMonstro.amarelo: 'assets/monstros/detail_yellow_horn_small.png',
    CorMonstro.roxo: 'assets/monstros/detail_dark_horn_small.png',
    CorMonstro.branco: 'assets/monstros/detail_white_horn_small.png',
  });

  const ChifresMonstro(this.caminhos);

  /// Caminhos de asset indexados por [CorMonstro].
  final Map<CorMonstro, String> caminhos;

  /// Caminho do asset para [cor], ou `null` para [ChifresMonstro.nenhum].
  String? caminho(CorMonstro cor) => caminhos[cor];
}
