import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';

const Map<Raridade, int> _pesosNormais = {
  Raridade.comum: Regras.pesoComum,
  Raridade.incomum: Regras.pesoIncomum,
  Raridade.raro: Regras.pesoRaro,
  Raridade.epico: Regras.pesoEpico,
  Raridade.lendario: Regras.pesoLendario,
};

const Map<Raridade, int> _pesosBau = {
  Raridade.raro: Regras.pesoBauRaro,
  Raridade.epico: Regras.pesoBauEpico,
  Raridade.lendario: Regras.pesoBauLendario,
};

final List<EfeitoItem> _efeitosEspeciais = EfeitoItem.values
    .where((efeito) => efeito != EfeitoItem.nenhum)
    .toList(growable: false);

/// Sorteia slot, raridade, bônus e efeito especial provisório de um item.
///
/// Quando [deBau] é `true`, restringe a raridade a raro, épico ou lendário com
/// os pesos de baú definidos em [Regras]. Se [minima] for informada, descarta
/// raridades inferiores a ela. O parâmetro [sorte] é mantido por compatibilidade
/// de API; o efeito Sorte atua na chance de queda em [caiItem] e no dado.
ItemSorteado sortearItem(
  Rng rng, {
  bool deBau = false,
  Raridade? minima,
  bool sorte = false,
}) {
  final slot = rng.escolher(Slot.values);
  final raridade = _sortearRaridade(rng, deBau: deBau, minima: minima);
  final (bonusMin, bonusMax) = _faixaBonus(raridade);
  final bonus = rng.inteiro(bonusMin, bonusMax);
  final efeitoEspecial = _temEfeitoEspecial(raridade)
      ? rng.escolher(_efeitosEspeciais)
      : EfeitoItem.nenhum;

  return ItemSorteado(
    slot: slot,
    raridade: raridade,
    bonus: bonus,
    efeitoEspecial: efeitoEspecial,
  );
}

/// Retorna `true` quando um combate vitorioso derruba um item.
///
/// Com [sorte] ativa, soma [Regras.bonusChanceItemSorte] à chance base de
/// [Regras.chanceItemCombate].
bool caiItem(Rng rng, {bool sorte = false}) {
  final chance = sorte
      ? Regras.chanceItemCombate + Regras.bonusChanceItemSorte
      : Regras.chanceItemCombate;
  return rng.chance(chance.clamp(0.0, 1.0));
}

Raridade _sortearRaridade(
  Rng rng, {
  required bool deBau,
  required Raridade? minima,
}) {
  final base = deBau ? _pesosBau : _pesosNormais;
  if (minima == null) {
    return rng.ponderado(base);
  }
  final filtrados = <Raridade, int>{
    for (final entrada in base.entries)
      if (entrada.key.index >= minima.index) entrada.key: entrada.value,
  };
  return rng.ponderado(filtrados);
}

bool _temEfeitoEspecial(Raridade raridade) =>
    raridade == Raridade.epico || raridade == Raridade.lendario;

(int, int) _faixaBonus(Raridade raridade) => switch (raridade) {
  Raridade.comum => (Regras.bonusMinComum, Regras.bonusMaxComum),
  Raridade.incomum => (Regras.bonusMinIncomum, Regras.bonusMaxIncomum),
  Raridade.raro => (Regras.bonusMinRaro, Regras.bonusMaxRaro),
  Raridade.epico => (Regras.bonusMinEpico, Regras.bonusMaxEpico),
  Raridade.lendario => (Regras.bonusMinLendario, Regras.bonusMaxLendario),
};
