import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/inventario.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/regras.dart';

Item _item(
  String id, {
  Slot slot = Slot.arma,
  int bonus = 2,
  Raridade raridade = Raridade.comum,
  String? nome,
}) {
  return Item(
    id: id,
    slot: slot,
    raridade: raridade,
    bonus: bonus,
    nome: nome ?? 'Item $id',
    descricao: 'Descrição de $id.',
    icone: 'espada',
  );
}

void main() {
  group('inventario.dart', () {
    test('equiparItem em slot vazio aumenta o atributo correspondente', () {
      const heroi = Heroi.inicial();
      final espada = _item('arma-1', slot: Slot.arma, bonus: 3);

      final res = equiparItem(heroi, espada);

      expect(res.descartado, isNull);
      expect(res.aviso, isNull);
      expect(res.heroi.equipamento.arma, espada);
      expect(res.heroi.atqEfetivo, Regras.atqInicial + 3);
      expect(res.heroi.mochila, isEmpty);
    });

    test('equiparItem troca o item antigo e move o antigo para a mochila', () {
      final armaAntiga = _item('arma-antiga', bonus: 2);
      final armaNova = _item('arma-nova', bonus: 5);
      final heroi = Heroi(
        pv: Regras.pvInicial,
        equipamento: Equipamento(arma: armaAntiga),
        mochila: [armaNova],
      );

      final res = equiparItem(heroi, armaNova);

      expect(res.descartado, isNull);
      expect(res.aviso, isNull);
      expect(res.heroi.equipamento.arma, armaNova);
      expect(res.heroi.mochila, [armaAntiga]);
      expect(res.heroi.atqEfetivo, Regras.atqInicial + 5);
    });

    test('trocar com item já na mochila cheia faz swap sem descartar', () {
      final armaEquipada = _item('arma-eq', bonus: 2);
      final mochilaCheia = [
        for (var i = 0; i < Regras.maxMochila; i++) _item('m-$i', bonus: i + 1),
      ];
      final alvo = mochilaCheia[2];
      final heroi = Heroi(
        pv: Regras.pvInicial,
        equipamento: Equipamento(arma: armaEquipada),
        mochila: mochilaCheia,
      );

      final res = equiparItem(heroi, alvo);

      expect(res.descartado, isNull);
      expect(res.aviso, isNull);
      expect(res.heroi.equipamento.arma, alvo);
      expect(res.heroi.mochila, hasLength(Regras.maxMochila));
      expect(res.heroi.mochila, contains(armaEquipada));
      expect(res.heroi.mochila, isNot(contains(alvo)));
    });

    test('equipar item novo de fora com mochila cheia descarta o antigo equipado e devolve aviso', () {
      final armaEquipada = _item('arma-velha', bonus: 1, nome: 'Adaga Velha');
      final mochilaCheia = [
        for (var i = 0; i < Regras.maxMochila; i++) _item('m-$i'),
      ];
      final armaNova = _item('arma-nova', bonus: 6);
      final heroi = Heroi(
        pv: Regras.pvInicial,
        equipamento: Equipamento(arma: armaEquipada),
        mochila: mochilaCheia,
      );

      final res = equiparItem(heroi, armaNova);

      expect(res.heroi.equipamento.arma, armaNova);
      expect(res.heroi.mochila, mochilaCheia);
      expect(res.descartado, armaEquipada);
      expect(res.aviso, contains('Adaga Velha'));
    });

    test('guardarItem respeita Regras.maxMochila e descarta o mais antigo com aviso', () {
      var heroi = const Heroi.inicial();
      for (var i = 0; i < Regras.maxMochila; i++) {
        final r = guardarItem(heroi, _item('g-$i', nome: 'Item $i'));
        heroi = r.heroi;
        expect(r.descartado, isNull);
        expect(r.aviso, isNull);
      }
      expect(heroi.mochila, hasLength(Regras.maxMochila));

      final extra = _item('g-extra', nome: 'Item Extra');
      final resCheia = guardarItem(heroi, extra);

      expect(resCheia.heroi.mochila, hasLength(Regras.maxMochila));
      expect(resCheia.heroi.mochila.last, extra);
      expect(resCheia.descartado?.id, 'g-0');
      expect(resCheia.aviso, contains('Item 0'));
    });

    test('trocar amuleto para bônus menor limita pv atual ao novo pvMax', () {
      final amuletoGrande = _item('am-1', slot: Slot.amuleto, bonus: 5);
      final amuletoMenor = _item('am-2', slot: Slot.amuleto, bonus: 1);
      final heroi = Heroi(
        pv: Regras.pvInicial + 10,
        equipamento: Equipamento(amuleto: amuletoGrande),
        mochila: [amuletoMenor],
      );

      final res = equiparItem(heroi, amuletoMenor);

      expect(
        res.heroi.pvMax,
        Regras.pvInicial + 1 * Regras.multiplicadorAmuleto,
      );
      expect(res.heroi.pv, res.heroi.pvMax);
    });
  });
}
