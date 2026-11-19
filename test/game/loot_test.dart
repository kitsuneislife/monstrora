import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/loot.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';

(int, int) _faixaEsperada(Raridade raridade) => switch (raridade) {
  Raridade.comum => (Regras.bonusMinComum, Regras.bonusMaxComum),
  Raridade.incomum => (Regras.bonusMinIncomum, Regras.bonusMaxIncomum),
  Raridade.raro => (Regras.bonusMinRaro, Regras.bonusMaxRaro),
  Raridade.epico => (Regras.bonusMinEpico, Regras.bonusMaxEpico),
  Raridade.lendario => (Regras.bonusMinLendario, Regras.bonusMaxLendario),
};

void main() {
  const totalSorteios = 10000;
  const toleranciaPp = 2.0;

  group('sortearItem', () {
    test('distribuicao normal respeita pesos 50/25/15/8/2 dentro de +/-2 pp', () {
      final rng = Rng(20261119);
      final contagens = <Raridade, int>{
        for (final raridade in Raridade.values) raridade: 0,
      };
      final contagensSlot = <Slot, int>{
        for (final slot in Slot.values) slot: 0,
      };

      for (var i = 0; i < totalSorteios; i++) {
        final item = sortearItem(rng);
        contagens[item.raridade] = contagens[item.raridade]! + 1;
        contagensSlot[item.slot] = contagensSlot[item.slot]! + 1;
      }

      final pesos = <Raridade, int>{
        Raridade.comum: Regras.pesoComum,
        Raridade.incomum: Regras.pesoIncomum,
        Raridade.raro: Regras.pesoRaro,
        Raridade.epico: Regras.pesoEpico,
        Raridade.lendario: Regras.pesoLendario,
      };
      final somaPesos = pesos.values.reduce((a, b) => a + b);

      for (final raridade in Raridade.values) {
        final esperadoPct = (pesos[raridade]! / somaPesos) * 100;
        final obtidoPct = (contagens[raridade]! / totalSorteios) * 100;
        expect(
          obtidoPct,
          closeTo(esperadoPct, toleranciaPp),
          reason:
              'Raridade $raridade fora da tolerancia: $obtidoPct% vs $esperadoPct%',
        );
      }

      for (final slot in Slot.values) {
        final obtidoPct = (contagensSlot[slot]! / totalSorteios) * 100;
        expect(obtidoPct, closeTo(100 / Slot.values.length, toleranciaPp));
      }
    });

    test('distribuicao de bau respeita pesos 15:8:2 (60/32/8) e zera comum/incomum', () {
      final rng = Rng(98765);
      final contagens = <Raridade, int>{
        for (final raridade in Raridade.values) raridade: 0,
      };

      for (var i = 0; i < totalSorteios; i++) {
        final item = sortearItem(rng, deBau: true);
        contagens[item.raridade] = contagens[item.raridade]! + 1;
      }

      expect(contagens[Raridade.comum], 0);
      expect(contagens[Raridade.incomum], 0);

      final pesosBau = <Raridade, int>{
        Raridade.raro: Regras.pesoBauRaro,
        Raridade.epico: Regras.pesoBauEpico,
        Raridade.lendario: Regras.pesoBauLendario,
      };
      final somaPesos = pesosBau.values.reduce((a, b) => a + b);

      for (final entrada in pesosBau.entries) {
        final esperadoPct = (entrada.value / somaPesos) * 100;
        final obtidoPct = (contagens[entrada.key]! / totalSorteios) * 100;
        expect(
          obtidoPct,
          closeTo(esperadoPct, toleranciaPp),
          reason:
              'Bau ${entrada.key} fora da tolerancia: $obtidoPct% vs $esperadoPct%',
        );
      }
    });

    test(
      'bonus sempre dentro da faixa e efeito especial apenas em epico/lendario',
      () {
        final rng = Rng(424242);
        final efeitosVistos = <EfeitoItem>{};
        final bonusVistosPorRaridade = <Raridade, Set<int>>{
          for (final raridade in Raridade.values) raridade: <int>{},
        };

        for (var i = 0; i < totalSorteios; i++) {
          final item = sortearItem(rng);
          final (minBonus, maxBonus) = _faixaEsperada(item.raridade);

          expect(item.bonus, inInclusiveRange(minBonus, maxBonus));
          bonusVistosPorRaridade[item.raridade]!.add(item.bonus);

          if (item.raridade == Raridade.epico ||
              item.raridade == Raridade.lendario) {
            expect(item.efeitoEspecial, isNot(EfeitoItem.nenhum));
            efeitosVistos.add(item.efeitoEspecial);
          } else {
            expect(item.efeitoEspecial, EfeitoItem.nenhum);
          }
        }

        for (final raridade in Raridade.values) {
          final (minBonus, maxBonus) = _faixaEsperada(raridade);
          expect(bonusVistosPorRaridade[raridade], contains(minBonus));
          expect(bonusVistosPorRaridade[raridade], contains(maxBonus));
        }

        final efeitosPossiveis = EfeitoItem.values
            .where((efeito) => efeito != EfeitoItem.nenhum)
            .toSet();
        expect(efeitosVistos, equals(efeitosPossiveis));
      },
    );

    test('respeita raridade minima em sorteios normais e de bau', () {
      for (final minima in Raridade.values) {
        final rngNormal = Rng(1000 + minima.index);
        final rngBau = Rng(2000 + minima.index);

        for (var i = 0; i < 1000; i++) {
          final normal = sortearItem(rngNormal, minima: minima);
          expect(normal.raridade.index, greaterThanOrEqualTo(minima.index));

          final bau = sortearItem(rngBau, deBau: true, minima: minima);
          expect(bau.raridade.index, greaterThanOrEqualTo(minima.index));
          expect(bau.raridade.index, greaterThanOrEqualTo(Raridade.raro.index));
        }
      }
    });

    test('mantem determinismo com mesma semente e parametro sorte', () {
      final rngA = Rng(777);
      final rngB = Rng(777);
      final rngSorte = Rng(777);

      for (var i = 0; i < 200; i++) {
        final itemA = sortearItem(rngA);
        final itemB = sortearItem(rngB);
        final itemSorte = sortearItem(rngSorte, sorte: true);

        expect(itemA, equals(itemB));
        expect(itemSorte, equals(itemA));
      }
    });
  });

  group('caiItem', () {
    test('sem sorte cai cerca de 30% e com sorte cerca de 40% (+/-2 pp)', () {
      final rngBase = Rng(13579);
      final rngSorte = Rng(24680);

      var quedasBase = 0;
      var quedasSorte = 0;

      for (var i = 0; i < totalSorteios; i++) {
        if (caiItem(rngBase)) {
          quedasBase++;
        }
        if (caiItem(rngSorte, sorte: true)) {
          quedasSorte++;
        }
      }

      final pctBase = (quedasBase / totalSorteios) * 100;
      final pctSorte = (quedasSorte / totalSorteios) * 100;

      expect(pctBase, closeTo(Regras.chanceItemCombate * 100, toleranciaPp));
      expect(
        pctSorte,
        closeTo(
          (Regras.chanceItemCombate + Regras.bonusChanceItemSorte) * 100,
          toleranciaPp,
        ),
      );
    });
  });
}
