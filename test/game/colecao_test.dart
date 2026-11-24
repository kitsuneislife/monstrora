import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/colecao.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/taverna.dart';

void main() {
  group('colecao', () {
    test('marcosAlcancados retorna apenas os marcos cruzados', () {
      expect(marcosAlcancados(0, 2), isEmpty);
      expect(marcosAlcancados(2, 3), const [MarcoColecao(domadas: 3, ouro: 25)]);
      expect(marcosAlcancados(3, 3), isEmpty);
      expect(marcosAlcancados(5, 6), const [MarcoColecao(domadas: 6, ouro: 50)]);
      expect(marcosAlcancados(2, 10), const [
        MarcoColecao(domadas: 3, ouro: 25),
        MarcoColecao(domadas: 6, ouro: 50),
        MarcoColecao(domadas: 10, ouro: 100),
      ]);
      expect(marcosAlcancados(14, 15), const [
        MarcoColecao(domadas: 15, ouro: 200),
      ]);
      expect(marcosAlcancados(15, 16), isEmpty);
    });

    test('proximoMarco retorna próximo alvo ou null após todos', () {
      expect(proximoMarco(0), const MarcoColecao(domadas: 3, ouro: 25));
      expect(proximoMarco(3), const MarcoColecao(domadas: 6, ouro: 50));
      expect(proximoMarco(6), const MarcoColecao(domadas: 10, ouro: 100));
      expect(proximoMarco(10), const MarcoColecao(domadas: 15, ouro: 200));
      expect(proximoMarco(15), isNull);
    });

    test('bonusIscaColecao e heroiInicial somam +1 isca ao atingir 6 domadas', () {
      final comCinco = Meta(
        especiesDomadas: {for (var i = 0; i < 5; i++) 'Criatura $i'},
      );
      expect(bonusIscaColecao(comCinco), 0);
      expect(heroiInicial(comCinco).iscas, Regras.iscasIniciais);

      final comSeis = Meta(
        especiesDomadas: {for (var i = 0; i < 6; i++) 'Criatura $i'},
      );
      expect(bonusIscaColecao(comSeis), Regras.bonusIscaMarcoColecao);
      expect(
        heroiInicial(comSeis).iscas,
        Regras.iscasIniciais + Regras.bonusIscaMarcoColecao,
      );
    });
  });
}
