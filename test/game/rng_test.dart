import 'package:flutter_test/flutter_test.dart';

import 'package:masmorra_viva/game/rng.dart';

void main() {
  group('Rng', () {
    test('mesma semente produz sequência idêntica em todos os métodos', () {
      const semente = 12345;
      final a = Rng(semente);
      final b = Rng(semente);

      const itens = ['espada', 'escudo', 'amuleto', 'poção'];
      const pesos = {
        'comum': 50,
        'incomum': 25,
        'raro': 15,
        'epico': 8,
        'lendario': 2,
      };

      for (var i = 0; i < 40; i++) {
        expect(a.d6(), b.d6());
        expect(a.d20(), b.d20());
        expect(a.inteiro(-10, 10), b.inteiro(-10, 10));
        expect(a.fracao(), b.fracao());
        expect(a.chance(0.35), b.chance(0.35));
        expect(a.escolher(itens), b.escolher(itens));
        expect(a.ponderado(pesos), b.ponderado(pesos));
      }

      expect(a.semente, semente);
      expect(a.avancos, b.avancos);
      expect(a.avancos, 40 * 7);
    });

    test('sementes diferentes produzem sequências diferentes', () {
      final a = Rng(1);
      final b = Rng(2);

      final seqA = List.generate(20, (_) => a.d20());
      final seqB = List.generate(20, (_) => b.d20());

      expect(seqA, isNot(equals(seqB)));
    });

    test(
      'retoma exatamente do mesmo ponto com avancos após sequência mista',
      () {
        const semente = 987654;
        final original = Rng(semente);

        const opcoes = ['norte', 'sul', 'leste', 'oeste'];
        const pesos = {'a': 3, 'b': 7, 'c': 10};

        // Sequência mista inicial de tamanho arbitrário.
        for (var i = 0; i < 5; i++) {
          original.d6();
          original.d20();
          original.fracao();
          original.chance(0.42);
          original.inteiro(10, 99);
          original.escolher(opcoes);
          original.ponderado(pesos);
        }

        expect(original.avancos, 35);

        final retomado = Rng(original.semente, avancos: original.avancos);
        expect(retomado.semente, original.semente);
        expect(retomado.avancos, 35);

        for (var i = 0; i < 50; i++) {
          expect(retomado.d6(), original.d6());
          expect(retomado.d20(), original.d20());
          expect(retomado.fracao(), original.fracao());
          expect(retomado.chance(0.5), original.chance(0.5));
          expect(retomado.inteiro(-5, 5), original.inteiro(-5, 5));
          expect(retomado.escolher(opcoes), original.escolher(opcoes));
          expect(retomado.ponderado(pesos), original.ponderado(pesos));
        }

        expect(retomado.avancos, original.avancos);
      },
    );

    test('aceita semente zero e negativa com retomada consistente', () {
      for (final semente in [0, -1, -424242]) {
        final r1 = Rng(semente);
        for (var i = 0; i < 12; i++) {
          r1.d6();
          r1.fracao();
        }
        final r2 = Rng(semente, avancos: r1.avancos);
        for (var i = 0; i < 15; i++) {
          expect(r2.d20(), r1.d20());
          expect(r2.chance(0.25), r1.chance(0.25));
        }
      }
    });

    test('limites inclusivos de d6, d20 e inteiro e intervalo de fracao', () {
      final rng = Rng(2026);
      final vistosD6 = <int>{};
      final vistosD20 = <int>{};
      final vistosInteiro = <int>{};

      for (var i = 0; i < 1000; i++) {
        final v6 = rng.d6();
        expect(v6, inInclusiveRange(1, 6));
        vistosD6.add(v6);

        final v20 = rng.d20();
        expect(v20, inInclusiveRange(1, 20));
        vistosD20.add(v20);

        final vInt = rng.inteiro(-2, 3);
        expect(vInt, inInclusiveRange(-2, 3));
        vistosInteiro.add(vInt);

        final f = rng.fracao();
        expect(f, greaterThanOrEqualTo(0.0));
        expect(f, lessThan(1.0));
      }

      expect(vistosD6, containsAll([1, 6]));
      expect(vistosD20, containsAll([1, 20]));
      expect(vistosInteiro, containsAll([-2, 3]));
    });

    test('casos degenerados avançam contador e respeitam domínio', () {
      final rng = Rng(77);

      expect(rng.inteiro(5, 5), 5);
      expect(rng.avancos, 1);

      expect(rng.escolher(['unico']), 'unico');
      expect(rng.avancos, 2);

      for (var i = 0; i < 20; i++) {
        expect(rng.chance(0.0), isFalse);
        expect(rng.chance(1.0), isTrue);
      }
      expect(rng.avancos, 42);
    });

    test('ponderado em 10.000 sorteios respeita pesos dentro de ±2 pp', () {
      final rng = Rng(42);
      const pesos = {
        'comum': 50,
        'incomum': 25,
        'raro': 15,
        'epico': 8,
        'lendario': 2,
      };
      const totalSorteios = 10000;
      final contagens = {for (final k in pesos.keys) k: 0};

      for (var i = 0; i < totalSorteios; i++) {
        final sorteado = rng.ponderado(pesos);
        contagens[sorteado] = contagens[sorteado]! + 1;
      }

      for (final entrada in pesos.entries) {
        final esperado = entrada.value / 100.0;
        final observado = contagens[entrada.key]! / totalSorteios;
        expect(
          observado,
          closeTo(esperado, 0.02),
          reason: 'Proporção fora da margem para ${entrada.key}',
        );
      }
    });

    test(
      'ponderado ignora entradas com peso zero e normaliza totais arbitrários',
      () {
        final rng = Rng(314);
        const pesos = {'nunca': 0, 'um': 1, 'tres': 3};
        const totalSorteios = 10000;
        final contagens = {'nunca': 0, 'um': 0, 'tres': 0};

        for (var i = 0; i < totalSorteios; i++) {
          final sorteado = rng.ponderado(pesos);
          contagens[sorteado] = contagens[sorteado]! + 1;
        }

        expect(contagens['nunca'], 0);
        expect(contagens['um']! / totalSorteios, closeTo(0.25, 0.02));
        expect(contagens['tres']! / totalSorteios, closeTo(0.75, 0.02));
      },
    );

    test('valida entradas inválidas sem corromper avancos', () {
      expect(() => Rng(1, avancos: -1), throwsArgumentError);

      final rng = Rng(10);
      expect(() => rng.inteiro(5, 4), throwsArgumentError);
      expect(() => rng.chance(-0.01), throwsArgumentError);
      expect(() => rng.chance(1.01), throwsArgumentError);
      expect(() => rng.chance(double.nan), throwsArgumentError);
      expect(() => rng.escolher(<int>[]), throwsArgumentError);
      expect(() => rng.ponderado(<String, int>{}), throwsArgumentError);
      expect(() => rng.ponderado({'a': -1, 'b': 5}), throwsArgumentError);
      expect(() => rng.ponderado({'a': 0, 'b': 0}), throwsArgumentError);

      expect(rng.avancos, 0);
    });
  });
}
