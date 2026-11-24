import 'dart:math';

import 'package:masmorra_viva/game/evolucao.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/tipos.dart';

/// Estado imutável de uma criatura na equipe do domador.
class Criatura {
  /// Cria uma criatura com [conteudo], [nivel], [xp], [pv], [recargaForte] e [evoluida].
  const Criatura({
    required this.conteudo,
    this.nivel = Regras.nivelInicialCriatura,
    this.xp = 0,
    required this.pv,
    this.recargaForte = 0,
    this.evoluida = false,
  });

  /// Cria uma criatura saudável no [nivel] informado, somando [bonusPv] ao PV inicial.
  factory Criatura.inicial(
    ConteudoMonstro conteudo, {
    int nivel = Regras.nivelInicialCriatura,
    int bonusPv = 0,
  }) {
    return Criatura(
      conteudo: conteudo,
      nivel: nivel,
      pv: Regras.pvCriatura(nivel) + bonusPv,
    );
  }

  /// Reconstrói [Criatura] a partir de JSON.
  factory Criatura.fromJson(Map<String, dynamic> json) {
    return Criatura(
      conteudo: ConteudoMonstro.fromJson(
        Map<String, dynamic>.from(json['conteudo'] as Map),
      ),
      nivel: (json['nivel'] as num).toInt(),
      xp: (json['xp'] as num).toInt(),
      pv: (json['pv'] as num).toInt(),
      recargaForte: (json['recargaForte'] as num?)?.toInt() ?? 0,
      evoluida: json['evoluida'] as bool? ?? false,
    );
  }

  /// Dados narrativos, visuais e elementais da criatura.
  final ConteudoMonstro conteudo;

  /// Nível atual da criatura (base 1).
  final int nivel;

  /// Experiência acumulada no nível atual.
  final int xp;

  /// Pontos de vida atuais (0 indica desmaiada).
  final int pv;

  /// Turnos restantes para o golpe forte ficar disponível novamente.
  final int recargaForte;

  /// Indica se esta criatura já atingiu sua evolução de nível 4.
  final bool evoluida;

  /// Elemento da criatura.
  Elemento get elemento => conteudo.elemento;

  /// PV máximo base derivado do [nivel] (antes dos bônus de Taverna e relíquias).
  int get pvMax => Regras.pvCriatura(nivel);

  /// Ataque base derivado do [nivel] (antes dos bônus de Taverna e relíquias).
  int get atq => Regras.atqCriatura(nivel);

  /// Defesa base derivada do [nivel] (antes dos bônus de Taverna e relíquias).
  int get def => Regras.defCriatura(nivel);

  /// Lista de golpes disponíveis para o [elemento] e [nivel] atuais.
  List<Golpe> get golpes => golpesDe(elemento, nivel);

  /// Verdadeiro quando a criatura não pode lutar até ser reanimada.
  bool get desmaiada => pv <= 0;

  /// Verdadeiro quando a criatura ainda pode lutar.
  bool get viva => pv > 0;

  /// Aplica [quantidade] de XP, subindo de nível quando atingir [Regras.xpParaNivel].
  ///
  /// Cada subida aumenta o PV máximo e cura a diferença de PV, respeitando
  /// o teto efetivo com [bonusPvMax] (Taverna + amuleto).
  Criatura ganharXp(int quantidade, {int bonusPvMax = 0}) {
    if (quantidade <= 0) {
      return this;
    }
    var novoNivel = nivel;
    var novoXp = xp + quantidade;
    var novoPv = pv;

    while (novoXp >= Regras.xpParaNivel(novoNivel)) {
      novoXp -= Regras.xpParaNivel(novoNivel);
      final pvMaxAntes = Regras.pvCriatura(novoNivel);
      novoNivel++;
      final deltaPv = Regras.pvCriatura(novoNivel) - pvMaxAntes;
      if (novoPv > 0) {
        novoPv = min(
          Regras.pvCriatura(novoNivel) + bonusPvMax,
          novoPv + deltaPv,
        );
      }
    }

    final atualizada = copyWith(nivel: novoNivel, xp: novoXp, pv: novoPv);
    if (!atualizada.evoluida && atualizada.nivel >= Regras.nivelEvolucao) {
      return evoluirCriatura(atualizada);
    }
    return atualizada;
  }

  /// Retorna uma cópia com os campos informados alterados.
  Criatura copyWith({
    ConteudoMonstro? conteudo,
    int? nivel,
    int? xp,
    int? pv,
    int? recargaForte,
    bool? evoluida,
  }) {
    return Criatura(
      conteudo: conteudo ?? this.conteudo,
      nivel: nivel ?? this.nivel,
      xp: xp ?? this.xp,
      pv: pv ?? this.pv,
      recargaForte: recargaForte ?? this.recargaForte,
      evoluida: evoluida ?? this.evoluida,
    );
  }

  /// Converte esta criatura para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'conteudo': conteudo.toJson(),
    'nivel': nivel,
    'xp': xp,
    'pv': pv,
    'recargaForte': recargaForte,
    'evoluida': evoluida,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Criatura &&
          runtimeType == other.runtimeType &&
          conteudo == other.conteudo &&
          nivel == other.nivel &&
          xp == other.xp &&
          pv == other.pv &&
          recargaForte == other.recargaForte &&
          evoluida == other.evoluida;

  @override
  int get hashCode =>
      Object.hash(conteudo, nivel, xp, pv, recargaForte, evoluida);
}
