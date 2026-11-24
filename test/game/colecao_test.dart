import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/colecao.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/taverna.dart';

void main() {
  group('colecao', () {
    test('marcosAlcancados retorna apenas os marcos cruzados', () {
      expect(marcosAlcancados(0, 2), isEmpty);
      expect(marcosAlcancados(2, 3), const [
        MarcoColecao(domadas: 3, ouro: 25),
      ]);
      expect(marcosAlcancados(3, 3), isEmpty);
      expect(marcosAlcancados(5, 6), const [
        MarcoColecao(domadas: 6, ouro: 50),
      ]);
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

    test(
      'bonusIscaColecao e heroiInicial somam +1 isca ao atingir 6 domadas',
      () {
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
      },
    );

    test(
      'montarCatalogoBestiario ordena iniciais, monstros e chefes sem repetir',
      () {
        const monstro = ConteudoMonstro(
          nome: 'Goblin da Planilha',
          descricao: 'Organizado.',
          personalidade: 'Metódico',
          aparencia: AparenciaMonstro(
            corpo: CorpoMonstro.a,
            cor: CorMonstro.verde,
            olhos: OlhosMonstro.cuteDark,
            boca: BocaMonstro.closedHappy,
            bracos: BracosMonstro.a,
            pernas: PernasMonstro.a,
          ),
          elemento: Elemento.terra,
          fraqueza: Elemento.gelo,
          falaEntrada: 'Oi',
          falaDerrota: 'Tchau',
        );
        const chefe = ConteudoMonstro(
          nome: 'Rei Burocrata',
          descricao: 'Chefe.',
          personalidade: 'Rígido',
          aparencia: AparenciaMonstro(
            corpo: CorpoMonstro.b,
            cor: CorMonstro.amarelo,
            olhos: OlhosMonstro.angryRed,
            boca: BocaMonstro.closedFangs,
            bracos: BracosMonstro.b,
            pernas: PernasMonstro.b,
          ),
          elemento: Elemento.sombra,
          fraqueza: Elemento.luz,
          falaEntrada: 'Pare',
          falaDerrota: 'Fui',
        );

        final catalogo = montarCatalogoBestiario(
          monstros: [inicialFogo, monstro, monstro],
          chefes: [chefe],
        );

        expect(catalogo.map((e) => e.monstro.nome).toList(), [
          inicialFogo.nome,
          inicialGelo.nome,
          inicialTerra.nome,
          'Goblin da Planilha',
          'Rei Burocrata',
        ]);
        expect(catalogo.where((e) => !e.ehChefe), hasLength(4));
        expect(
          catalogo.where((e) => e.ehChefe).single.monstro.nome,
          'Rei Burocrata',
        );
      },
    );
  });
}
