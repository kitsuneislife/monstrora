import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';

/// Coordenada normalizada (`0..1`) e escala relativa de uma parte do monstro.
class PontoEncaixe {
  /// Cria um ponto de encaixe imutável no quadrado normalizado do monstro.
  const PontoEncaixe({required this.x, required this.y, required this.escala});

  /// Posição horizontal normalizada (`0.0` = esquerda, `1.0` = direita).
  final double x;

  /// Posição vertical normalizada (`0.0` = topo, `1.0` = base).
  final double y;

  /// Tamanho relativo da caixa da parte em relação ao tamanho total do monstro.
  final double escala;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PontoEncaixe &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y &&
          escala == other.escala;

  @override
  int get hashCode => Object.hash(x, y, escala);
}

/// Conjunto completo de pontos de encaixe para um formato de [CorpoMonstro].
///
/// Convenções de âncora (alinhadas à geometria dos sprites Kenney):
/// - [corpo], [olhoEsquerdo], [olhoDireito] e [boca]: centro da parte.
/// - [bracoEsquerdo]: canto superior direito (ombro espelhado) da caixa do braço.
/// - [bracoDireito]: canto superior esquerdo (ombro) da caixa do braço.
/// - [pernaEsquerda]: canto superior direito (quadril espelhado) da caixa da perna.
/// - [pernaDireita]: canto superior esquerdo (quadril) da caixa da perna.
/// - [chifreEsquerdo]: canto inferior direito (base espelhada) da caixa do ornamento.
/// - [chifreDireito]: canto inferior esquerdo (base) da caixa do ornamento.
class EncaixeCorpo {
  /// Cria a configuração imutável de encaixes para um tipo de corpo.
  const EncaixeCorpo({
    required this.corpo,
    required this.olhoEsquerdo,
    required this.olhoDireito,
    required this.boca,
    required this.bracoEsquerdo,
    required this.bracoDireito,
    required this.pernaEsquerda,
    required this.pernaDireita,
    required this.chifreEsquerdo,
    required this.chifreDireito,
  });

  /// Centro e escala do tronco.
  final PontoEncaixe corpo;

  /// Centro e escala do olho esquerdo.
  final PontoEncaixe olhoEsquerdo;

  /// Centro e escala do olho direito.
  final PontoEncaixe olhoDireito;

  /// Centro e escala da boca.
  final PontoEncaixe boca;

  /// Âncora do ombro esquerdo (tuck interno no tronco).
  final PontoEncaixe bracoEsquerdo;

  /// Âncora do ombro direito (tuck interno no tronco).
  final PontoEncaixe bracoDireito;

  /// Âncora do quadril esquerdo (tuck interno na base do tronco).
  final PontoEncaixe pernaEsquerda;

  /// Âncora do quadril direito (tuck interno na base do tronco).
  final PontoEncaixe pernaDireita;

  /// Âncora da base do chifre/ornamento esquerdo.
  final PontoEncaixe chifreEsquerdo;

  /// Âncora da base do chifre/ornamento direito.
  final PontoEncaixe chifreDireito;
}

/// Pontos de encaixe calibrados para cada [CorpoMonstro] (`a`..`f`).
///
/// Membros e ornamentos são ancorados levemente para dentro da silhueta de cada
/// tronco para que nenhuma variante fique visualmente solta.
const Map<CorpoMonstro, EncaixeCorpo> encaixesPorCorpo = {
  // Corpo A: quadrado arredondado (330x330).
  CorpoMonstro.a: EncaixeCorpo(
    corpo: PontoEncaixe(x: 0.50, y: 0.48, escala: 0.50),
    olhoEsquerdo: PontoEncaixe(x: 0.41, y: 0.42, escala: 0.15),
    olhoDireito: PontoEncaixe(x: 0.59, y: 0.42, escala: 0.15),
    boca: PontoEncaixe(x: 0.50, y: 0.57, escala: 0.21),
    bracoEsquerdo: PontoEncaixe(x: 0.30, y: 0.44, escala: 0.34),
    bracoDireito: PontoEncaixe(x: 0.70, y: 0.44, escala: 0.34),
    pernaEsquerda: PontoEncaixe(x: 0.43, y: 0.67, escala: 0.28),
    pernaDireita: PontoEncaixe(x: 0.57, y: 0.67, escala: 0.28),
    chifreEsquerdo: PontoEncaixe(x: 0.37, y: 0.28, escala: 0.18),
    chifreDireito: PontoEncaixe(x: 0.63, y: 0.28, escala: 0.18),
  ),

  // Corpo B: círculo (384x384).
  CorpoMonstro.b: EncaixeCorpo(
    corpo: PontoEncaixe(x: 0.50, y: 0.48, escala: 0.52),
    olhoEsquerdo: PontoEncaixe(x: 0.41, y: 0.43, escala: 0.15),
    olhoDireito: PontoEncaixe(x: 0.59, y: 0.43, escala: 0.15),
    boca: PontoEncaixe(x: 0.50, y: 0.57, escala: 0.21),
    bracoEsquerdo: PontoEncaixe(x: 0.29, y: 0.46, escala: 0.34),
    bracoDireito: PontoEncaixe(x: 0.71, y: 0.46, escala: 0.34),
    pernaEsquerda: PontoEncaixe(x: 0.43, y: 0.68, escala: 0.27),
    pernaDireita: PontoEncaixe(x: 0.57, y: 0.68, escala: 0.27),
    chifreEsquerdo: PontoEncaixe(x: 0.38, y: 0.29, escala: 0.18),
    chifreDireito: PontoEncaixe(x: 0.62, y: 0.29, escala: 0.18),
  ),

  // Corpo C: gota invertida larga no topo (282x388).
  CorpoMonstro.c: EncaixeCorpo(
    corpo: PontoEncaixe(x: 0.50, y: 0.47, escala: 0.56),
    olhoEsquerdo: PontoEncaixe(x: 0.42, y: 0.39, escala: 0.14),
    olhoDireito: PontoEncaixe(x: 0.58, y: 0.39, escala: 0.14),
    boca: PontoEncaixe(x: 0.50, y: 0.53, escala: 0.19),
    bracoEsquerdo: PontoEncaixe(x: 0.35, y: 0.46, escala: 0.33),
    bracoDireito: PontoEncaixe(x: 0.65, y: 0.46, escala: 0.33),
    pernaEsquerda: PontoEncaixe(x: 0.45, y: 0.68, escala: 0.27),
    pernaDireita: PontoEncaixe(x: 0.55, y: 0.68, escala: 0.27),
    chifreEsquerdo: PontoEncaixe(x: 0.39, y: 0.25, escala: 0.17),
    chifreDireito: PontoEncaixe(x: 0.61, y: 0.25, escala: 0.17),
  ),

  // Corpo D: pera larga na base (348x364).
  CorpoMonstro.d: EncaixeCorpo(
    corpo: PontoEncaixe(x: 0.50, y: 0.48, escala: 0.54),
    olhoEsquerdo: PontoEncaixe(x: 0.42, y: 0.43, escala: 0.14),
    olhoDireito: PontoEncaixe(x: 0.58, y: 0.43, escala: 0.14),
    boca: PontoEncaixe(x: 0.50, y: 0.57, escala: 0.21),
    bracoEsquerdo: PontoEncaixe(x: 0.32, y: 0.48, escala: 0.34),
    bracoDireito: PontoEncaixe(x: 0.68, y: 0.48, escala: 0.34),
    pernaEsquerda: PontoEncaixe(x: 0.42, y: 0.68, escala: 0.27),
    pernaDireita: PontoEncaixe(x: 0.58, y: 0.68, escala: 0.27),
    chifreEsquerdo: PontoEncaixe(x: 0.41, y: 0.28, escala: 0.17),
    chifreDireito: PontoEncaixe(x: 0.59, y: 0.28, escala: 0.17),
  ),

  // Corpo E: cápsula alta e estreita (264x500).
  CorpoMonstro.e: EncaixeCorpo(
    corpo: PontoEncaixe(x: 0.50, y: 0.46, escala: 0.60),
    olhoEsquerdo: PontoEncaixe(x: 0.43, y: 0.35, escala: 0.13),
    olhoDireito: PontoEncaixe(x: 0.57, y: 0.35, escala: 0.13),
    boca: PontoEncaixe(x: 0.50, y: 0.48, escala: 0.18),
    bracoEsquerdo: PontoEncaixe(x: 0.38, y: 0.44, escala: 0.32),
    bracoDireito: PontoEncaixe(x: 0.62, y: 0.44, escala: 0.32),
    pernaEsquerda: PontoEncaixe(x: 0.45, y: 0.69, escala: 0.26),
    pernaDireita: PontoEncaixe(x: 0.55, y: 0.69, escala: 0.26),
    chifreEsquerdo: PontoEncaixe(x: 0.42, y: 0.22, escala: 0.16),
    chifreDireito: PontoEncaixe(x: 0.58, y: 0.22, escala: 0.16),
  ),

  // Corpo F: cápsula alta e fofa (340x472).
  CorpoMonstro.f: EncaixeCorpo(
    corpo: PontoEncaixe(x: 0.50, y: 0.46, escala: 0.58),
    olhoEsquerdo: PontoEncaixe(x: 0.42, y: 0.37, escala: 0.14),
    olhoDireito: PontoEncaixe(x: 0.58, y: 0.37, escala: 0.14),
    boca: PontoEncaixe(x: 0.50, y: 0.51, escala: 0.20),
    bracoEsquerdo: PontoEncaixe(x: 0.34, y: 0.45, escala: 0.33),
    bracoDireito: PontoEncaixe(x: 0.66, y: 0.45, escala: 0.33),
    pernaEsquerda: PontoEncaixe(x: 0.44, y: 0.68, escala: 0.27),
    pernaDireita: PontoEncaixe(x: 0.56, y: 0.68, escala: 0.27),
    chifreEsquerdo: PontoEncaixe(x: 0.40, y: 0.23, escala: 0.17),
    chifreDireito: PontoEncaixe(x: 0.60, y: 0.23, escala: 0.17),
  ),
};

/// Combinação fixa de partes usada no Plano B quando `montagemLivre == false`.
class PresetPlanoB {
  /// Cria um preset fixo de partes para um formato de corpo.
  const PresetPlanoB({
    required this.olhos,
    required this.boca,
    required this.bracos,
    required this.pernas,
    required this.chifres,
  });

  /// Variante fixa de olhos.
  final OlhosMonstro olhos;

  /// Variante fixa de boca.
  final BocaMonstro boca;

  /// Variante fixa de braços.
  final BracosMonstro bracos;

  /// Variante fixa de pernas.
  final PernasMonstro pernas;

  /// Variante fixa de chifres/ornamentos.
  final ChifresMonstro chifres;
}

/// Presets fixos do Plano B indexados por [CorpoMonstro].
const Map<CorpoMonstro, PresetPlanoB> presetsPlanoBPorCorpo = {
  CorpoMonstro.a: PresetPlanoB(
    olhos: OlhosMonstro.cuteLight,
    boca: BocaMonstro.closedHappy,
    bracos: BracosMonstro.a,
    pernas: PernasMonstro.a,
    chifres: ChifresMonstro.hornSmall,
  ),
  CorpoMonstro.b: PresetPlanoB(
    olhos: OlhosMonstro.blue,
    boca: BocaMonstro.a,
    bracos: BracosMonstro.b,
    pernas: PernasMonstro.b,
    chifres: ChifresMonstro.antennaSmall,
  ),
  CorpoMonstro.c: PresetPlanoB(
    olhos: OlhosMonstro.angryRed,
    boca: BocaMonstro.closedFangs,
    bracos: BracosMonstro.c,
    pernas: PernasMonstro.c,
    chifres: ChifresMonstro.hornLarge,
  ),
  CorpoMonstro.d: PresetPlanoB(
    olhos: OlhosMonstro.humanGreen,
    boca: BocaMonstro.c,
    bracos: BracosMonstro.d,
    pernas: PernasMonstro.d,
    chifres: ChifresMonstro.earRound,
  ),
  CorpoMonstro.e: PresetPlanoB(
    olhos: OlhosMonstro.yellow,
    boca: BocaMonstro.closedTeeth,
    bracos: BracosMonstro.e,
    pernas: PernasMonstro.e,
    chifres: ChifresMonstro.antennaLarge,
  ),
  CorpoMonstro.f: PresetPlanoB(
    olhos: OlhosMonstro.cuteDark,
    boca: BocaMonstro.b,
    bracos: BracosMonstro.a,
    pernas: PernasMonstro.c,
    chifres: ChifresMonstro.ear,
  ),
};

/// Aplica o Plano B à [aparencia], preservando `cor` e `corpo` e substituindo
/// as demais partes pelo preset fixo do respectivo [CorpoMonstro].
AparenciaMonstro aplicarPlanoB(AparenciaMonstro aparencia) {
  final preset = presetsPlanoBPorCorpo[aparencia.corpo]!;
  return aparencia.copyWith(
    olhos: preset.olhos,
    boca: preset.boca,
    bracos: preset.bracos,
    pernas: preset.pernas,
    chifres: preset.chifres,
  );
}
