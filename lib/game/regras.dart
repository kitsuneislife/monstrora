/// Constantes de balanceamento e fórmulas puras do jogo Masmorra Viva.
///
/// Todos os números de jogo vivem aqui para manter `lib/game/` centralizado e
/// facilitar o ajuste no playtest.
abstract final class Regras {
  // Herói inicial / Domador e criaturas
  static const int pvInicial = 30;
  static const int atqInicial = 5;
  static const int defInicial = 1;
  static const int feiticosBase = 1;
  static const int pocoesIniciais = 0;
  static const int maxMochila = 6; // provisório D-10
  static const int maxPocoes = 3; // provisório D-03
  static const int multiplicadorAmuleto = 2; // provisório D-05
  static const int atqMinimo = 1; // provisório D-07
  static const int defMinimo = 0;

  // Equipe, criaturas e progressão (F8)
  static const int maxEquipe = 3;
  static const int iscasIniciais = 3;
  static const int nivelInicialCriatura = 1;
  static const int pvPorNivelCriatura = 10;
  static const int atqPorNivelCriatura = 3;
  static const int divisorNivelDefCriatura = 2;
  static int pvCriatura(int nivel) =>
      pvInicial + (nivel - 1) * pvPorNivelCriatura;
  static int atqCriatura(int nivel) =>
      atqInicial + (nivel - 1) * atqPorNivelCriatura;
  static int defCriatura(int nivel) =>
      defInicial + (nivel - 1) ~/ divisorNivelDefCriatura;
  static int xpVitoria(int andar) => 15 + 5 * andar;
  static const int divisorXpBanco = 2;
  static int xpParaNivel(int nivel) => 22 * nivel;
  static const int nivelEvolucao = 4;

  // Domar (F8)
  static const double chanceDomarBase = 0.10;
  static const double chanceDomarFerido = 0.55;
  static const double bonusDomarAtordoado = 0.15;
  static const double penalidadeDomarElite = 0.15;
  static const double chanceDomarMax = 0.95;
  static int nivelDomado(int andar) => 1 + (andar - 1) ~/ 2;
  static const double chanceIscaBau = 0.20;

  // Combate
  static const int danoMinimo = 1;
  static const int divisorDefender = 2;
  static const int curaDefender = 1;
  static const double curaPocaoFracao = 0.5; // provisório D-03
  static const int ajusteDanoMonstro = 3; // provisório D-01

  // Tipos e golpes (F8)
  static const double multVantagem = 1.5;
  static const double multNeutro = 1.0;
  static const double multDesvantagem = 0.5;
  static const int poderGolpeNeutro = 10;
  static const int poderGolpeElemental = 12;
  static const int poderGolpeForte = 18;
  static const int divisorPoderGolpe = 10;
  static const int recargaGolpeForte = 3;
  static const int nivelGolpeForte = 3;
  static const double chanceStatusElemental = 0.25;
  static const double chanceStatusAtordoarElemental = 0.15;
  static const double chanceStatusForte = 0.50;
  static const double chanceStatusAtordoarForte = 0.35;

  // Fórmulas de monstro por andar
  static const double multPvMonstro = 1.95;
  static int pvMonstro(int andar) => ((8 + 4 * andar) * multPvMonstro).round();
  static int atqMonstro(int andar) => 2 + andar;
  static int defMonstro(int andar) => andar ~/ 3; // provisório D-01

  // Traços de monstro e elites (F8g)
  static const double fatorBlindado = 0.5;
  static const double fracaoEspinhoso = 0.2;
  static const double fracaoRegenera = 0.08;
  static const double multFurioso = 1.5;
  static const double limiarFurioso = 0.5;
  static const double multOportunista = 1.5;
  static const double chanceTracoPorAndar = 0.10;
  static const double chanceTracoMax = 0.6;
  static double chanceTraco(int andar) =>
      (chanceTracoPorAndar * andar).clamp(0.0, chanceTracoMax);
  static const double multPvElite = 1.4;
  static const int bonusAtqElite = 2;
  static const int multOuroElite = 2;
  static const double multXpElite = 1.5;
  static const int iscasBonusElite = 1;

  // Intenção do inimigo (F8)
  static const int pesoIntencaoAtaque = 55;
  static const int pesoIntencaoCarregar = 25;
  static const int pesoIntencaoDefender = 10;
  static const int pesoIntencaoCura = 10;
  static const double limiarIntencaoCura = 0.5;
  static const double fracaoCuraMonstro = 0.20;
  static const int mediaD6Intencao = 3;

  // Chefe (andar 8)
  static const int andarChefe = 8;
  static const double multPvChefe = 2.5;
  static const int bonusAtqChefe = 2;
  static const double limiarFase2 = 0.6;
  static const double limiarFase3 = 0.25;
  static const int bonusAtqFase2 = 1; // provisório D-02
  static const int bonusAtqFase3 = 2; // provisório D-02
  static const int rolagensD6Fase3 = 2; // provisório D-02
  static const int faseInicial = 1;
  static const int fase2 = 2;
  static const int fase3 = 3;

  // Status em combate
  static const int divisorQueimar = 3; // provisório D-08
  static const int turnosQueimando = 3; // provisório D-08
  static const int turnosAtordoado = 1;
  static const int turnosAtordoadoForte = 2;
  static const double fatorEnfraquecido = 0.6; // provisório D-08
  static const int turnosEnfraquecido = 2; // provisório D-08

  // Recompensas de combate
  static const int ouroBaseMonstro = 3; // provisório D-04
  static int ouroMonstro(int andar) =>
      ouroBaseMonstro + andar; // provisório D-04
  static const int ouroChefe = 20; // provisório D-04
  static const double chanceItemCombate = 0.30; // provisório D-04

  // Mapa
  static const int totalAndares = 8;
  static const int colunasMapa = 3;
  static const int colunaChefe = 1;
  static const int andarInicial = 1;
  static const int andarMinElite = 3;
  static const int andarPreChefe = 7;
  static const int minSalasPorAndar = 2;
  static const int maxSalasPorAndar = 3;
  static const int pesoSalaCombate = 50;
  static const int pesoSalaElite = 12;
  static const int pesoSalaEvento = 20;
  static const int pesoSalaBau = 15;
  static const int pesoSalaFogueira = 15;
  static const double curaFogueiraFracao = 0.40;

  // Loot e raridades
  static const int pesoComum = 50;
  static const int pesoIncomum = 25;
  static const int pesoRaro = 15;
  static const int pesoEpico = 8;
  static const int pesoLendario = 2;
  static const int pesoBauRaro = 15;
  static const int pesoBauEpico = 8;
  static const int pesoBauLendario = 2;
  static const int bonusMinComum = 1;
  static const int bonusMaxComum = 2;
  static const int bonusMinIncomum = 2;
  static const int bonusMaxIncomum = 3;
  static const int bonusMinRaro = 3;
  static const int bonusMaxRaro = 4;
  static const int bonusMinEpico = 5;
  static const int bonusMaxEpico = 6;
  static const int bonusMinLendario = 7;
  static const int bonusMaxLendario = 9;

  // Efeitos especiais de item
  static const double chanceItemQueimar = 0.25; // provisório D-06
  static const int danoItemQueimar = 2; // provisório D-06
  static const int turnosItemQueimar = 3; // provisório D-06
  static const double chanceItemCongelar = 0.15; // provisório D-06
  static const int turnosItemCongelar = 1; // provisório D-06
  static const double fracaoRouboVida = 0.20; // provisório D-06
  static const int minRouboVida = 1; // provisório D-06
  static const int danoEspinhos = 2; // provisório D-06
  static const int bonusD6Sorte = 1; // provisório D-06
  static const double bonusChanceItemSorte = 0.10; // provisório D-06
  static const double fracaoSegundaChance = 0.30; // provisório D-06

  // Eventos
  static const int ouroEventoLeve = 5; // provisório D-07
  static const int ouroEventoMedia = 10; // provisório D-07
  static const int ouroEventoForte = 20; // provisório D-07
  static const int danoEventoLeve = 3; // provisório D-07
  static const int danoEventoMedia = 6; // provisório D-07
  static const int danoEventoForte = 10; // provisório D-07
  static const int pvMinimoPerdeVida = 1; // provisório D-07
  static const int curaEventoLeve = 5; // provisório D-07
  static const int curaEventoMedia = 10; // provisório D-07
  static const int curaEventoForte = 15; // provisório D-07
  static const int maldicaoLeveAtq = 1; // provisório D-07
  static const int maldicaoMediaAtq = 1; // provisório D-07
  static const int maldicaoMediaDef = 1; // provisório D-07
  static const int maldicaoForteAtq = 2; // provisório D-07

  // Taverna (meta-progressão)
  static const int investimentoTier2 = 3;
  static const List<int> custosCoracaoDePedra = [20, 40, 80];
  static const int bonusPvCoracaoDePedra = 5;
  static const List<int> custosBracoForte = [30, 60, 120];
  static const int bonusAtqBracoForte = 1;
  static const List<int> custosPeleGrossa = [30, 60, 120];
  static const int bonusDefPeleGrossa = 1;
  static const List<int> custosSegundaFaisca = [150];
  static const int bonusFeiticoSegundaFaisca = 1;
  static const List<int> custosMochilaVelha = [50];
  static const int bonusPocaoMochilaVelha = 1;
  static const List<int> custosBolsaDeIscas = [40, 80];
  static const int bonusIscaBolsaDeIscas = 1;
  static const List<int> custosBrasaAcolhedora = [60, 120];
  static const double bonusCuraBrasaAcolhedora = 0.15;
  static const List<int> custosInstintoSelvagem = [180];
  static const int bonusRecargaInstintoSelvagem = 1;
  static const List<int> custosLacoFirme = [70, 140];
  static const double bonusDomarLacoFirme = 0.05;

  // Feitiço Livre
  static int poderBaseFeitico(int andar) => 6 + 2 * andar;
  static const double multPotenciaFraca = 0.6;
  static const double multPotenciaMedia = 1.0;
  static const double multPotenciaForte = 1.5;
  static const double multCriticoFeitico = 1.5;
  static const int criatividadeMinOuro = 4;
  static const int multOuroCriatividade = 2;
  static const int criatividadeMin = 1;
  static const int criatividadeMax = 5;
  static const int limiteTextoFeitico = 120;
  static const Duration intervaloFeitico = Duration(seconds: 2);

  // Dados
  static const int ladosD6 = 6;
  static const int ladosD20 = 20;

  // Codex
  static const int vagasCodex = 12; // provisório

  // Bestiário e coleção (F8h)
  static const List<int> marcosColecao = [3, 6, 10, 15];
  static const List<int> ouroMarcoColecao = [25, 50, 100, 200];
  static const int metaIscaMarcoColecao = 6;
  static const int bonusIscaMarcoColecao = 1;
}
