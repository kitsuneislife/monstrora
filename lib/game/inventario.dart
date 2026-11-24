import 'dart:math';

import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/regras.dart';

/// Resultado imutável de equipar ou guardar um item no inventário do herói.
class ResultadoInventario {
  /// Cria um resultado com o novo estado do [heroi] e eventual descarte.
  const ResultadoInventario({required this.heroi, this.descartado, this.aviso});

  /// Estado atualizado do herói após a operação.
  final Heroi heroi;

  /// Item descartado caso a mochila já estivesse cheia, ou `null`.
  final Item? descartado;

  /// Aviso legível descrevendo eventual descarte, ou `null`.
  final String? aviso;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResultadoInventario &&
          runtimeType == other.runtimeType &&
          heroi == other.heroi &&
          descartado == other.descartado &&
          aviso == other.aviso;

  @override
  int get hashCode => Object.hash(heroi, descartado, aviso);
}

/// Equipa [item] no slot correspondente de [heroi] e move o antigo à mochila.
///
/// Se [item] já estava na mochila, é removido dela antes de acomodar o antigo
/// (permitindo troca direta mesmo com a mochila cheia). Quando a mochila já
/// atingiu [Regras.maxMochila] e não havia espaço para o item antigo, o antigo é
/// descartado e devolvido em [ResultadoInventario.descartado] com aviso.
ResultadoInventario equiparItem(Heroi heroi, Item item) {
  final novaMochila = List<Item>.from(heroi.mochila);
  final indiceNaMochila = novaMochila.indexWhere((e) => e.id == item.id);
  if (indiceNaMochila >= 0) {
    novaMochila.removeAt(indiceNaMochila);
  }

  final antigo = switch (item.slot) {
    Slot.arma => heroi.equipamento.arma,
    Slot.armadura => heroi.equipamento.armadura,
    Slot.amuleto => heroi.equipamento.amuleto,
  };

  final novoEquipamento = switch (item.slot) {
    Slot.arma => heroi.equipamento.copyWith(arma: item),
    Slot.armadura => heroi.equipamento.copyWith(armadura: item),
    Slot.amuleto => heroi.equipamento.copyWith(amuleto: item),
  };

  Item? descartado;
  String? aviso;
  if (antigo != null) {
    if (novaMochila.length < Regras.maxMochila) {
      novaMochila.add(antigo);
    } else {
      descartado = antigo;
      aviso = 'Mochila cheia: ${antigo.nome} foi descartado.';
    }
  }

  final heroiComEquip = heroi.copyWith(
    equipamento: novoEquipamento,
    mochila: List<Item>.unmodifiable(novaMochila),
  );
  final equipeLimitada = [
    for (final criatura in heroiComEquip.equipe)
      criatura.copyWith(pv: min(criatura.pv, heroiComEquip.pvMaxDe(criatura))),
  ];
  final novoHeroi = heroiComEquip.copyWith(
    equipe: List.unmodifiable(equipeLimitada),
  );

  return ResultadoInventario(
    heroi: novoHeroi,
    descartado: descartado,
    aviso: aviso,
  );
}

/// Guarda [item] na mochila de [heroi], descartando o mais antigo se cheia.
ResultadoInventario guardarItem(Heroi heroi, Item item) {
  final novaMochila = List<Item>.from(heroi.mochila);
  Item? descartado;
  String? aviso;

  if (novaMochila.length >= Regras.maxMochila) {
    descartado = novaMochila.removeAt(0);
    aviso = 'Mochila cheia: ${descartado.nome} foi descartado.';
  }
  novaMochila.add(item);

  return ResultadoInventario(
    heroi: heroi.copyWith(mochila: List<Item>.unmodifiable(novaMochila)),
    descartado: descartado,
    aviso: aviso,
  );
}
