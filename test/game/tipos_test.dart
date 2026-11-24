import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/tipos.dart';

void main() {
  group('Tabela de tipos', () {
    const vantagensEsperadas = <(Elemento, Elemento), double>{
      // Anel: fogo > gelo > terra > raio > fogo
      (Elemento.fogo, Elemento.gelo): Regras.multVantagem,
      (Elemento.gelo, Elemento.terra): Regras.multVantagem,
      (Elemento.terra, Elemento.raio): Regras.multVantagem,
      (Elemento.raio, Elemento.fogo): Regras.multVantagem,
      // Inverso do anel (desvantagem)
      (Elemento.gelo, Elemento.fogo): Regras.multDesvantagem,
      (Elemento.terra, Elemento.gelo): Regras.multDesvantagem,
      (Elemento.raio, Elemento.terra): Regras.multDesvantagem,
      (Elemento.fogo, Elemento.raio): Regras.multDesvantagem,
      // Luz e sombra são mutuamente fortes
      (Elemento.luz, Elemento.sombra): Regras.multVantagem,
      (Elemento.sombra, Elemento.luz): Regras.multVantagem,
    };

    test('cobre cada par (atacante, defensor) de todos os elementos', () {
      for (final atacante in Elemento.values) {
        for (final defensor in Elemento.values) {
          final esperado =
              vantagensEsperadas[(atacante, defensor)] ?? Regras.multNeutro;
          expect(
            multiplicadorTipo(atacante, defensor),
            esperado,
            reason: '${atacante.name} -> ${defensor.name}',
          );
        }
      }
    });

    test('fraquezaDe bate com o anel, luz/sombra e nenhum', () {
      expect(fraquezaDe(Elemento.fogo), Elemento.raio);
      expect(fraquezaDe(Elemento.gelo), Elemento.fogo);
      expect(fraquezaDe(Elemento.terra), Elemento.gelo);
      expect(fraquezaDe(Elemento.raio), Elemento.terra);
      expect(fraquezaDe(Elemento.luz), Elemento.sombra);
      expect(fraquezaDe(Elemento.sombra), Elemento.luz);
      expect(fraquezaDe(Elemento.nenhum), Elemento.nenhum);

      for (final elemento in Elemento.values) {
        if (elemento == Elemento.nenhum) continue;
        expect(
          multiplicadorTipo(fraquezaDe(elemento), elemento),
          Regras.multVantagem,
        );
      }
    });

    test('proximoElementoNoAnel avança no anel e alterna luz/sombra', () {
      expect(proximoElementoNoAnel(Elemento.fogo), Elemento.gelo);
      expect(proximoElementoNoAnel(Elemento.gelo), Elemento.terra);
      expect(proximoElementoNoAnel(Elemento.terra), Elemento.raio);
      expect(proximoElementoNoAnel(Elemento.raio), Elemento.fogo);
      expect(proximoElementoNoAnel(Elemento.luz), Elemento.sombra);
      expect(proximoElementoNoAnel(Elemento.sombra), Elemento.luz);
      expect(proximoElementoNoAnel(Elemento.nenhum), Elemento.fogo);
    });
  });

  group('Tabela de golpes', () {
    test('níveis 1 e 2 devolvem neutro (10) e elemental (12)', () {
      for (final elemento in Elemento.values) {
        for (final nivel in [1, 2]) {
          final golpes = golpesDe(elemento, nivel);
          expect(golpes, hasLength(2));
          expect(golpes[0].elemento, Elemento.nenhum);
          expect(golpes[0].poder, Regras.poderGolpeNeutro);
          expect(golpes[0].recarga, 0);
          expect(golpes[1].elemento, elemento);
          expect(golpes[1].poder, Regras.poderGolpeElemental);
          expect(golpes[1].recarga, 0);
        }
      }
    });

    test('nível 3+ inclui golpe forte (18) com recarga 3', () {
      for (final elemento in Elemento.values) {
        final golpes = golpesDe(elemento, Regras.nivelGolpeForte);
        expect(golpes, hasLength(3));
        expect(golpes[2].elemento, elemento);
        expect(golpes[2].poder, Regras.poderGolpeForte);
        expect(golpes[2].recarga, Regras.recargaGolpeForte);
        expect(golpes[2].ehForte, isTrue);
      }
    });
  });
}
