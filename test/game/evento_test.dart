import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/evento.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/partida.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';

Partida _criarPartida({
  Heroi? heroi,
  int ouroGanho = 0,
  int semente = 42,
  int contadorRng = 0,
}) {
  return Partida(
    semente: semente,
    contadorRng: contadorRng,
    mapa: const Mapa(),
    heroi: heroi ?? const Heroi.inicial(),
    ouroGanho: ouroGanho,
  );
}

OpcaoEvento _opcao(EfeitoEvento efeito, Intensidade intensidade) {
  return OpcaoEvento(
    rotulo: 'Escolha',
    resultado: 'Algo aconteceu.',
    efeito: efeito,
    intensidade: intensidade,
  );
}

void main() {
  group('aplicarOpcao — 18 combinações efeito x intensidade', () {
    group('ganhaOuro', () {
      final casos = <(Intensidade, int)>[
        (Intensidade.leve, Regras.ouroEventoLeve),
        (Intensidade.media, Regras.ouroEventoMedia),
        (Intensidade.forte, Regras.ouroEventoForte),
      ];

      for (final (intensidade, esperado) in casos) {
        test('${intensidade.name} soma $esperado ao ouroGanho', () {
          final partida = _criarPartida(ouroGanho: 12);
          final res = aplicarOpcao(
            partida,
            _opcao(EfeitoEvento.ganhaOuro, intensidade),
            Rng(1),
          );

          expect(res.deltaOuro, esperado);
          expect(res.partida.ouroGanho, 12 + esperado);
          expect(res.deltaPv, 0);
          expect(res.deltaAtq, 0);
          expect(res.deltaDef, 0);
          expect(res.itemSorteado, isNull);
          expect(res.partida.heroi, partida.heroi);
        });
      }
    });

    group('perdeVida', () {
      final casos = <(Intensidade, int)>[
        (Intensidade.leve, Regras.danoEventoLeve),
        (Intensidade.media, Regras.danoEventoMedia),
        (Intensidade.forte, Regras.danoEventoForte),
      ];

      for (final (intensidade, dano) in casos) {
        test('${intensidade.name} reduz $dano PV', () {
          final partida = _criarPartida();
          final res = aplicarOpcao(
            partida,
            _opcao(EfeitoEvento.perdeVida, intensidade),
            Rng(1),
          );

          expect(res.deltaPv, -dano);
          expect(res.partida.heroi.pv, partida.heroi.pv - dano);
          expect(res.deltaOuro, 0);
          expect(res.deltaAtq, 0);
          expect(res.deltaDef, 0);
          expect(res.itemSorteado, isNull);
        });
      }
    });

    group('cura', () {
      final casos = <(Intensidade, int)>[
        (Intensidade.leve, Regras.curaEventoLeve),
        (Intensidade.media, Regras.curaEventoMedia),
        (Intensidade.forte, Regras.curaEventoForte),
      ];

      for (final (intensidade, cura) in casos) {
        test('${intensidade.name} recupera $cura PV', () {
          final partida = _criarPartida(
            heroi: const Heroi.inicial().copyWith(pv: 10),
          );
          final res = aplicarOpcao(
            partida,
            _opcao(EfeitoEvento.cura, intensidade),
            Rng(1),
          );

          expect(res.deltaPv, cura);
          expect(res.partida.heroi.pv, 10 + cura);
          expect(res.deltaOuro, 0);
          expect(res.deltaAtq, 0);
          expect(res.deltaDef, 0);
          expect(res.itemSorteado, isNull);
        });
      }
    });

    group('ganhaItem', () {
      final casos = <(Intensidade, Raridade)>[
        (Intensidade.leve, Raridade.comum),
        (Intensidade.media, Raridade.raro),
        (Intensidade.forte, Raridade.epico),
      ];

      for (final (intensidade, minima) in casos) {
        test(
          '${intensidade.name} devolve ItemSorteado com raridade >= ${minima.name}',
          () {
            for (var semente = 1; semente <= 50; semente++) {
              final partida = _criarPartida(semente: semente);
              final rng = Rng(semente);
              final res = aplicarOpcao(
                partida,
                _opcao(EfeitoEvento.ganhaItem, intensidade),
                rng,
              );

              expect(res.itemSorteado, isNotNull);
              expect(
                res.itemSorteado!.raridade.index,
                greaterThanOrEqualTo(minima.index),
              );
              expect(res.deltaOuro, 0);
              expect(res.deltaPv, 0);
              expect(res.deltaAtq, 0);
              expect(res.deltaDef, 0);
              expect(res.partida.heroi, partida.heroi);
              expect(res.partida.contadorRng, rng.avancos);
            }
          },
        );
      }

      test('ganhaItem é determinístico para a mesma semente', () {
        final partida = _criarPartida(semente: 77);
        final opcao = _opcao(EfeitoEvento.ganhaItem, Intensidade.media);

        final resA = aplicarOpcao(partida, opcao, Rng(77));
        final resB = aplicarOpcao(partida, opcao, Rng(77));

        expect(resA, resB);
      });

      test('ganhaItem funciona com amuleto de sorte equipado', () {
        const amuletoSorte = Item(
          id: 'amuleto-sorte',
          slot: Slot.amuleto,
          raridade: Raridade.epico,
          bonus: 5,
          efeitoEspecial: EfeitoItem.sorte,
          nome: 'Trevo de Prata',
          descricao: 'Traz boa fortuna.',
          icone: 'amuleto',
        );
        final partida = _criarPartida(
          semente: 99,
          heroi: const Heroi.inicial().copyWith(
            equipamento: const Equipamento(amuleto: amuletoSorte),
          ),
        );
        final res = aplicarOpcao(
          partida,
          _opcao(EfeitoEvento.ganhaItem, Intensidade.forte),
          Rng(99),
        );

        expect(res.itemSorteado, isNotNull);
        expect(
          res.itemSorteado!.raridade.index,
          greaterThanOrEqualTo(Raridade.epico.index),
        );
      });
    });

    group('maldicao', () {
      test('leve reduz 1 ATQ', () {
        final partida = _criarPartida();
        final res = aplicarOpcao(
          partida,
          _opcao(EfeitoEvento.maldicao, Intensidade.leve),
          Rng(1),
        );

        expect(res.deltaAtq, -Regras.maldicaoLeveAtq);
        expect(res.deltaDef, 0);
        expect(
          res.partida.heroi.maldicaoAtq,
          partida.heroi.maldicaoAtq + Regras.maldicaoLeveAtq,
        );
        expect(res.partida.heroi.maldicaoDef, partida.heroi.maldicaoDef);
        expect(
          res.partida.heroi.atqEfetivo,
          partida.heroi.atqEfetivo - Regras.maldicaoLeveAtq,
        );
        expect(res.partida.heroi.defEfetiva, partida.heroi.defEfetiva);
      });

      test('media reduz 1 ATQ e 1 DEF', () {
        final partida = _criarPartida();
        final res = aplicarOpcao(
          partida,
          _opcao(EfeitoEvento.maldicao, Intensidade.media),
          Rng(1),
        );

        expect(res.deltaAtq, -Regras.maldicaoMediaAtq);
        expect(res.deltaDef, -Regras.maldicaoMediaDef);
        expect(
          res.partida.heroi.maldicaoAtq,
          partida.heroi.maldicaoAtq + Regras.maldicaoMediaAtq,
        );
        expect(
          res.partida.heroi.maldicaoDef,
          partida.heroi.maldicaoDef + Regras.maldicaoMediaDef,
        );
        expect(
          res.partida.heroi.atqEfetivo,
          partida.heroi.atqEfetivo - Regras.maldicaoMediaAtq,
        );
        expect(
          res.partida.heroi.defEfetiva,
          partida.heroi.defEfetiva - Regras.maldicaoMediaDef,
        );
      });

      test('forte reduz 2 ATQ', () {
        final partida = _criarPartida();
        final res = aplicarOpcao(
          partida,
          _opcao(EfeitoEvento.maldicao, Intensidade.forte),
          Rng(1),
        );

        expect(res.deltaAtq, -Regras.maldicaoForteAtq);
        expect(res.deltaDef, 0);
        expect(
          res.partida.heroi.maldicaoAtq,
          partida.heroi.maldicaoAtq + Regras.maldicaoForteAtq,
        );
        expect(res.partida.heroi.maldicaoDef, partida.heroi.maldicaoDef);
        expect(
          res.partida.heroi.atqEfetivo,
          partida.heroi.atqEfetivo - Regras.maldicaoForteAtq,
        );
        expect(res.partida.heroi.defEfetiva, partida.heroi.defEfetiva);
      });
    });

    group('nada', () {
      for (final intensidade in Intensidade.values) {
        test('${intensidade.name} não altera a partida', () {
          final partida = _criarPartida(ouroGanho: 7);
          final res = aplicarOpcao(
            partida,
            _opcao(EfeitoEvento.nada, intensidade),
            Rng(1),
          );

          expect(res.partida, partida);
          expect(res.deltaOuro, 0);
          expect(res.deltaPv, 0);
          expect(res.deltaAtq, 0);
          expect(res.deltaDef, 0);
          expect(res.itemSorteado, isNull);
        });
      }
    });
  });

  group('limites e travas de segurança', () {
    test('perdeVida nunca deixa PV abaixo de 1 (não mata o herói)', () {
      final quaseMorto = _criarPartida(
        heroi: const Heroi.inicial().copyWith(pv: 4),
      );
      final res = aplicarOpcao(
        quaseMorto,
        _opcao(EfeitoEvento.perdeVida, Intensidade.forte),
        Rng(1),
      );

      expect(res.partida.heroi.pv, Regras.pvMinimoPerdeVida);
      expect(res.deltaPv, -3);

      final comUmPv = _criarPartida(
        heroi: const Heroi.inicial().copyWith(pv: 1),
      );
      final resUm = aplicarOpcao(
        comUmPv,
        _opcao(EfeitoEvento.perdeVida, Intensidade.leve),
        Rng(1),
      );

      expect(resUm.partida.heroi.pv, Regras.pvMinimoPerdeVida);
      expect(resUm.deltaPv, 0);
    });

    test('cura nunca ultrapassa pvMax (base ou com amuleto)', () {
      final quaseCheio = _criarPartida(
        heroi: const Heroi.inicial().copyWith(pv: 26),
      );
      final res = aplicarOpcao(
        quaseCheio,
        _opcao(EfeitoEvento.cura, Intensidade.media),
        Rng(1),
      );

      expect(res.partida.heroi.pv, quaseCheio.heroi.pvMax);
      expect(res.deltaPv, 4);

      final cheio = _criarPartida();
      final resCheio = aplicarOpcao(
        cheio,
        _opcao(EfeitoEvento.cura, Intensidade.forte),
        Rng(1),
      );

      expect(resCheio.partida.heroi.pv, cheio.heroi.pvMax);
      expect(resCheio.deltaPv, 0);

      const amuleto = Item(
        id: 'amuleto-1',
        slot: Slot.amuleto,
        raridade: Raridade.raro,
        bonus: 3,
        nome: 'Amuleto de Jade',
        descricao: 'Aumenta a vitalidade.',
        icone: 'amuleto',
      );
      final comAmuleto = _criarPartida(
        heroi: const Heroi.inicial().copyWith(
          pv: 32,
          equipamento: const Equipamento(amuleto: amuleto),
        ),
      );
      final resAmuleto = aplicarOpcao(
        comAmuleto,
        _opcao(EfeitoEvento.cura, Intensidade.forte),
        Rng(1),
      );

      expect(comAmuleto.heroi.pvMax, 36);
      expect(resAmuleto.partida.heroi.pv, 36);
      expect(resAmuleto.deltaPv, 4);
    });

    test('maldicao mantém atqEfetivo >= 1 e defEfetiva >= 0', () {
      final atqMinimo = _criarPartida(
        heroi: const Heroi.inicial().copyWith(maldicaoAtq: 4),
      );
      expect(atqMinimo.heroi.atqEfetivo, Regras.atqMinimo);

      final resAtqNoPiso = aplicarOpcao(
        atqMinimo,
        _opcao(EfeitoEvento.maldicao, Intensidade.forte),
        Rng(1),
      );
      expect(resAtqNoPiso.partida.heroi.atqEfetivo, Regras.atqMinimo);
      expect(resAtqNoPiso.deltaAtq, 0);
      expect(
        resAtqNoPiso.partida.heroi.maldicaoAtq,
        4 + Regras.maldicaoForteAtq,
      );

      final atqQuaseMinimo = _criarPartida(
        heroi: const Heroi.inicial().copyWith(maldicaoAtq: 3),
      );
      expect(atqQuaseMinimo.heroi.atqEfetivo, 2);

      final resAtqParcial = aplicarOpcao(
        atqQuaseMinimo,
        _opcao(EfeitoEvento.maldicao, Intensidade.forte),
        Rng(1),
      );
      expect(resAtqParcial.partida.heroi.atqEfetivo, Regras.atqMinimo);
      expect(resAtqParcial.deltaAtq, -1);

      final defMinima = _criarPartida(
        heroi: const Heroi.inicial().copyWith(maldicaoDef: 1),
      );
      expect(defMinima.heroi.defEfetiva, Regras.defMinimo);

      final resDefNoPiso = aplicarOpcao(
        defMinima,
        _opcao(EfeitoEvento.maldicao, Intensidade.media),
        Rng(1),
      );
      expect(resDefNoPiso.partida.heroi.defEfetiva, Regras.defMinimo);
      expect(resDefNoPiso.deltaDef, 0);
      expect(
        resDefNoPiso.partida.heroi.maldicaoDef,
        1 + Regras.maldicaoMediaDef,
      );
    });
  });
}
