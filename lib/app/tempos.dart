/// Durações oficiais de movimento e feedback da interface.
abstract final class Tempos {
  /// Pressionar botão (afunda a altura do lip).
  static const toque = Duration(milliseconds: 80);

  /// Abrir painel, folha ou toast (curva Back out).
  static const pop = Duration(milliseconds: 220);

  /// Flash branco no impacto de golpe.
  static const flash = Duration(milliseconds: 80);

  /// Compressão (squash) do monstro ao receber dano.
  static const squash = Duration(milliseconds: 120);

  /// Subida do número de dano flutuante.
  static const numeroSobe = Duration(milliseconds: 600);

  /// Pausa de impacto em golpe crítico.
  static const pausaCritico = Duration(milliseconds: 60);

  /// Tremida da tela em golpe crítico.
  static const tremidaCritico = Duration(milliseconds: 350);

  /// Pisca da borda vermelha quando o herói leva dano.
  static const danoHeroi = Duration(milliseconds: 150);

  /// Queda ou subida direta do preenchimento da barra de vida.
  static const barraValor = Duration(milliseconds: 250);

  /// Atraso e queda do rastro claro na barra de vida.
  static const barraRastro = Duration(milliseconds: 500);

  /// Tempo mínimo de giro do d20 enquanto a IA responde.
  static const dadoMinimo = Duration(milliseconds: 1200);

  /// Intervalo por letra na narração em máquina de escrever.
  static const letra = Duration(milliseconds: 25);

  /// Voo das moedas ganhas até a pílula do HUD.
  static const ouroVoa = Duration(milliseconds: 500);

  /// Duração da celebração de item lendário.
  static const lendario = Duration(milliseconds: 1500);

  /// Pulinho da pílula de moeda ao somar ouro.
  static const puloMoeda = Duration(milliseconds: 300);

  /// Permanência de um toast visível antes de sumir.
  static const toastVisivel = Duration(seconds: 2);

  /// Ciclo de respiração ociosa do monstro.
  static const respiracao = Duration(milliseconds: 2400);

  /// Um ciclo do deslize diagonal da estampa do fundo.
  static const deslizeFundo = Duration(seconds: 12);

  /// Volta completa dos raios de revelação.
  static const raiosGiro = Duration(seconds: 22);

  /// Ciclo de brilho na revelação de recompensa.
  static const brilho = Duration(milliseconds: 1800);

  /// Lunge of an attacker toward its target (wind-up, dash and return).
  static const investida = Duration(milliseconds: 360);

  /// Moment inside [investida] when the lunge reaches the target.
  static const impactoInvestida = Duration(milliseconds: 160);

  /// Faint, defeat or tame of a creature (flash, shrink and fade).
  static const desfecho = Duration(milliseconds: 620);

  /// Pop-in of a creature entering the arena.
  static const entrada = Duration(milliseconds: 440);

  /// Head shake of a monster that resisted taming.
  static const sacudida = Duration(milliseconds: 420);

  /// Gap between the steps of one combat turn on the arena, long enough for
  /// each lunge to land before the next starts.
  static const intervaloTurno = Duration(milliseconds: 380);
}
