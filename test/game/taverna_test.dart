import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/taverna.dart';

Item _criarItem({
  required String id,
  required Raridade raridade,
  EfeitoItem efeito = EfeitoItem.nenhum,
  String nome = 'Lâmina Antiga',
}) {
  return Item(
    id: id,
    slot: Slot.arma,
    raridade: raridade,
    bonus: 7,
    efeitoEspecial: efeito,
    nome: nome,
    descricao: 'Forjada nas profundezas.',
    icone: 'espada_lendaria',
  );
}

Meta _metaComTodasMelhoriasMax() {
  var meta = const Meta(ouro: 2000);
  for (final melhoria in Melhoria.values) {
    for (var i = 0; i < melhoria.nivelMaximo; i++) {
      meta = comprar(meta, melhoria);
    }
  }
  return meta;
}

void main() {
  group('MelhoriaInfo', () {
    test('custos e níveis máximos batem com a tabela da Taverna', () {
      expect(Melhoria.coracaoDePedra.custos, [20, 40, 80]);
      expect(Melhoria.coracaoDePedra.nivelMaximo, 3);

      expect(Melhoria.bracoForte.custos, [30, 60, 120]);
      expect(Melhoria.bracoForte.nivelMaximo, 3);

      expect(Melhoria.peleGrossa.custos, [30, 60, 120]);
      expect(Melhoria.peleGrossa.nivelMaximo, 3);

      expect(Melhoria.segundaFaisca.custos, [150]);
      expect(Melhoria.segundaFaisca.nivelMaximo, 1);

      expect(Melhoria.mochilaVelha.custos, [50]);
      expect(Melhoria.mochilaVelha.nivelMaximo, 1);

      expect(Melhoria.bolsaDeIscas.custos, Regras.custosBolsaDeIscas);
      expect(Melhoria.bolsaDeIscas.nivelMaximo, 2);

      expect(Melhoria.brasaAcolhedora.custos, Regras.custosBrasaAcolhedora);
      expect(Melhoria.brasaAcolhedora.nivelMaximo, 2);

      expect(Melhoria.instintoSelvagem.custos, Regras.custosInstintoSelvagem);
      expect(Melhoria.instintoSelvagem.nivelMaximo, 1);

      expect(Melhoria.lacoFirme.custos, Regras.custosLacoFirme);
      expect(Melhoria.lacoFirme.nivelMaximo, 2);

      for (final melhoria in Melhoria.values) {
        expect(melhoria.nome, isNotEmpty);
        expect(melhoria.descricao, isNotEmpty);
      }
    });

    test('ramos, tiers e RamoInfo organizam todas as melhorias', () {
      expect(Melhoria.coracaoDePedra.ramo, RamoMelhoria.vigor);
      expect(Melhoria.peleGrossa.ramo, RamoMelhoria.vigor);
      expect(Melhoria.brasaAcolhedora.ramo, RamoMelhoria.vigor);

      expect(Melhoria.bracoForte.ramo, RamoMelhoria.garra);
      expect(Melhoria.segundaFaisca.ramo, RamoMelhoria.garra);
      expect(Melhoria.instintoSelvagem.ramo, RamoMelhoria.garra);

      expect(Melhoria.bolsaDeIscas.ramo, RamoMelhoria.domador);
      expect(Melhoria.mochilaVelha.ramo, RamoMelhoria.domador);
      expect(Melhoria.lacoFirme.ramo, RamoMelhoria.domador);

      for (final melhoria in Melhoria.values) {
        final ehTier2 =
            melhoria == Melhoria.brasaAcolhedora ||
            melhoria == Melhoria.instintoSelvagem ||
            melhoria == Melhoria.lacoFirme;
        expect(melhoria.tier, ehTier2 ? 2 : 1);
      }

      expect(RamoMelhoria.vigor.nome, 'Vigor');
      expect(RamoMelhoria.garra.nome, 'Garra');
      expect(RamoMelhoria.domador.nome, 'Domador');
      for (final ramo in RamoMelhoria.values) {
        expect(ramo.lema, isNotEmpty);
      }

      expect(RamoMelhoria.vigor.melhorias, [
        Melhoria.coracaoDePedra,
        Melhoria.peleGrossa,
        Melhoria.brasaAcolhedora,
      ]);
      expect(RamoMelhoria.garra.melhorias, [
        Melhoria.bracoForte,
        Melhoria.segundaFaisca,
        Melhoria.instintoSelvagem,
      ]);
      expect(RamoMelhoria.domador.melhorias, [
        Melhoria.bolsaDeIscas,
        Melhoria.mochilaVelha,
        Melhoria.lacoFirme,
      ]);
    });

    test('resumoEfeito cobre níveis 0, 1 e máximo de cada melhoria', () {
      for (final melhoria in Melhoria.values) {
        expect(melhoria.resumoEfeito(0), '—');
      }

      expect(Melhoria.coracaoDePedra.resumoEfeito(1), '+5 PV');
      expect(Melhoria.coracaoDePedra.resumoEfeito(2), '+10 PV');
      expect(
        Melhoria.coracaoDePedra.resumoEfeito(
          Melhoria.coracaoDePedra.nivelMaximo,
        ),
        '+15 PV',
      );

      expect(Melhoria.bracoForte.resumoEfeito(1), '+1 ATQ');
      expect(Melhoria.bracoForte.resumoEfeito(2), '+2 ATQ');
      expect(
        Melhoria.bracoForte.resumoEfeito(Melhoria.bracoForte.nivelMaximo),
        '+3 ATQ',
      );

      expect(Melhoria.peleGrossa.resumoEfeito(1), '+1 DEF');
      expect(
        Melhoria.peleGrossa.resumoEfeito(Melhoria.peleGrossa.nivelMaximo),
        '+3 DEF',
      );

      expect(Melhoria.segundaFaisca.resumoEfeito(1), '+1 feitiço');
      expect(Melhoria.mochilaVelha.resumoEfeito(1), '+1 poção');

      expect(Melhoria.bolsaDeIscas.resumoEfeito(1), '+1 isca');
      expect(
        Melhoria.bolsaDeIscas.resumoEfeito(Melhoria.bolsaDeIscas.nivelMaximo),
        '+2 iscas',
      );

      expect(Melhoria.brasaAcolhedora.resumoEfeito(1), '+15% cura');
      expect(
        Melhoria.brasaAcolhedora.resumoEfeito(
          Melhoria.brasaAcolhedora.nivelMaximo,
        ),
        '+30% cura',
      );

      expect(Melhoria.instintoSelvagem.resumoEfeito(1), '-1 recarga');

      expect(Melhoria.lacoFirme.resumoEfeito(1), '+5% domar');
      expect(
        Melhoria.lacoFirme.resumoEfeito(Melhoria.lacoFirme.nivelMaximo),
        '+10% domar',
      );
    });

    test('bolsaDeIscas aumenta as iscas iniciais por nível', () {
      var meta = const Meta(ouro: 500);
      expect(heroiInicial(meta).iscas, Regras.iscasIniciais);

      meta = comprar(meta, Melhoria.bolsaDeIscas);
      expect(heroiInicial(meta).iscas, Regras.iscasIniciais + 1);

      meta = comprar(meta, Melhoria.bolsaDeIscas);
      expect(heroiInicial(meta).iscas, Regras.iscasIniciais + 2);
    });
  });

  group('custoProximo, faltam e comprar', () {
    test('custoProximo avança por nível e retorna null no máximo', () {
      var meta = const Meta(ouro: 200);

      expect(custoProximo(meta, Melhoria.coracaoDePedra), 20);
      meta = comprar(meta, Melhoria.coracaoDePedra);
      expect(meta.ouro, 180);
      expect(meta.nivelDe(Melhoria.coracaoDePedra), 1);

      expect(custoProximo(meta, Melhoria.coracaoDePedra), 40);
      meta = comprar(meta, Melhoria.coracaoDePedra);
      expect(meta.ouro, 140);
      expect(meta.nivelDe(Melhoria.coracaoDePedra), 2);

      expect(custoProximo(meta, Melhoria.coracaoDePedra), 80);
      meta = comprar(meta, Melhoria.coracaoDePedra);
      expect(meta.ouro, 60);
      expect(meta.nivelDe(Melhoria.coracaoDePedra), 3);

      expect(custoProximo(meta, Melhoria.coracaoDePedra), isNull);
    });

    test(
      'faltam calcula corretamente quando falta, sobra ou está no máximo',
      () {
        const semOuro = Meta.inicial();
        expect(faltam(semOuro, Melhoria.coracaoDePedra), 20);
        expect(faltam(semOuro, Melhoria.bracoForte), 30);
        expect(faltam(semOuro, Melhoria.peleGrossa), 30);
        expect(faltam(semOuro, Melhoria.segundaFaisca), 150);
        expect(faltam(semOuro, Melhoria.mochilaVelha), 50);

        const parcial = Meta(ouro: 15);
        expect(faltam(parcial, Melhoria.coracaoDePedra), 5);

        const exato = Meta(ouro: 20);
        expect(faltam(exato, Melhoria.coracaoDePedra), 0);

        const sobrando = Meta(ouro: 100);
        expect(faltam(sobrando, Melhoria.coracaoDePedra), 0);

        const maximizadoSemOuro = Meta(
          ouro: 0,
          niveisMelhorias: {Melhoria.mochilaVelha: 1},
        );
        expect(faltam(maximizadoSemOuro, Melhoria.mochilaVelha), 0);
      },
    );

    test('comprar lança StateError quando ouro é insuficiente', () {
      const meta = Meta(ouro: 19);
      expect(
        () => comprar(meta, Melhoria.coracaoDePedra),
        throwsA(isA<StateError>()),
      );
      expect(meta.ouro, 19);
      expect(meta.nivelDe(Melhoria.coracaoDePedra), 0);
    });

    test('comprar lança StateError quando já está no nível máximo', () {
      const meta = Meta(
        ouro: 999,
        niveisMelhorias: {Melhoria.segundaFaisca: 1},
      );
      expect(
        () => comprar(meta, Melhoria.segundaFaisca),
        throwsA(isA<StateError>()),
      );
    });

    test('comprar lança StateError quando melhoria tier 2 está travada', () {
      const metaTravada = Meta(
        ouro: 500,
        niveisMelhorias: {Melhoria.coracaoDePedra: 2},
      );
      expect(investidoNoRamo(metaTravada, RamoMelhoria.vigor), 2);
      expect(desbloqueada(metaTravada, Melhoria.coracaoDePedra), isTrue);
      expect(desbloqueada(metaTravada, Melhoria.brasaAcolhedora), isFalse);
      expect(faltaParaDesbloquear(metaTravada, Melhoria.coracaoDePedra), 0);
      expect(faltaParaDesbloquear(metaTravada, Melhoria.brasaAcolhedora), 1);

      expect(
        () => comprar(metaTravada, Melhoria.brasaAcolhedora),
        throwsA(isA<StateError>()),
      );

      final destravada = comprar(metaTravada, Melhoria.peleGrossa);
      expect(investidoNoRamo(destravada, RamoMelhoria.vigor), 3);
      expect(desbloqueada(destravada, Melhoria.brasaAcolhedora), isTrue);
      expect(faltaParaDesbloquear(destravada, Melhoria.brasaAcolhedora), 0);

      final aposCompra = comprar(destravada, Melhoria.brasaAcolhedora);
      expect(aposCompra.nivelDe(Melhoria.brasaAcolhedora), 1);
      // Investimento no ramo soma apenas tier 1.
      expect(investidoNoRamo(aposCompra, RamoMelhoria.vigor), 3);
    });

    test('Meta.fromJson carrega JSON antigo e ignora chaves desconhecidas', () {
      final jsonAntigo = <String, dynamic>{
        'ouro': 90,
        'niveisMelhorias': {
          'coracaoDePedra': 2,
          'mochilaVelha': 1,
          'melhoriaInexistenteFutura': 4,
        },
      };

      final meta = Meta.fromJson(jsonAntigo);
      expect(meta.ouro, 90);
      expect(meta.nivelDe(Melhoria.coracaoDePedra), 2);
      expect(meta.nivelDe(Melhoria.mochilaVelha), 1);
      expect(meta.nivelDe(Melhoria.brasaAcolhedora), 0);
      expect(meta.nivelDe(Melhoria.instintoSelvagem), 0);
      expect(meta.nivelDe(Melhoria.lacoFirme), 0);
      expect(meta.niveisMelhorias, hasLength(2));
    });

    test('comprar preserva outros dados da meta e mantém mapa imutável', () {
      const entrada = EntradaCodex(
        id: 'lend_1',
        nome: 'Sol Partido',
        descricao: 'Brilha no escuro.',
        efeito: EfeitoItem.queimar,
        icone: 'espada',
        dataIso: '2026-11-19',
      );
      const recorde = RecordeMeta(maiorAndar: 4, partidasJogadas: 2);
      const meta = Meta(ouro: 50, codex: [entrada], recorde: recorde);

      final atualizada = comprar(meta, Melhoria.mochilaVelha);
      expect(atualizada.ouro, 0);
      expect(atualizada.nivelDe(Melhoria.mochilaVelha), 1);
      expect(atualizada.codex, [entrada]);
      expect(atualizada.recorde, recorde);
      expect(
        () => atualizada.niveisMelhorias[Melhoria.bracoForte] = 1,
        throwsUnsupportedError,
      );
    });
  });

  group('heroiInicial e feiticosPorCombate', () {
    test('meta inicial gera domador padrão de Regras e 1 feitiço', () {
      const meta = Meta.inicial();
      final heroi = heroiInicial(meta);

      expect(heroi.equipe, hasLength(1));
      expect(heroi.ativa, 0);
      expect(heroi.iscas, Regras.iscasIniciais);
      expect(heroi.bonusPv, 0);
      expect(heroi.pv, Regras.pvInicial);
      expect(heroi.pvMax, Regras.pvInicial);
      expect(heroi.bonusAtq, 0);
      expect(heroi.atqEfetivo, Regras.atqInicial);
      expect(heroi.bonusDef, 0);
      expect(heroi.defEfetiva, Regras.defInicial);
      expect(heroi.bonusCuraFogueira, 0);
      expect(heroi.reducaoRecarga, 0);
      expect(heroi.bonusDomar, 0);
      expect(heroi.pocoes, Regras.pocoesIniciais);
      expect(feiticosPorCombate(meta), Regras.feiticosBase);
    });

    test('todas as melhorias no máximo geram 45 PV, 8 ATQ, 4 DEF, 2 feitiços e 1 poção', () {
      final metaMax = _metaComTodasMelhoriasMax();
      final heroi = heroiInicial(metaMax);

      expect(heroi.bonusPv, 15);
      expect(heroi.pv, 45);
      expect(heroi.pvMax, 45);
      expect(heroi.bonusAtq, 3);
      expect(heroi.atqEfetivo, 8);
      expect(heroi.bonusDef, 3);
      expect(heroi.defEfetiva, 4);
      expect(heroi.bonusCuraFogueira, closeTo(0.30, 1e-9));
      expect(heroi.reducaoRecarga, 1);
      expect(heroi.bonusDomar, closeTo(0.10, 1e-9));
      expect(heroi.pocoes, 1);
      expect(feiticosPorCombate(metaMax), 2);

      // Ida e volta em JSON preserva os três campos novos; JSON antigo assume 0.
      final restaurado = Heroi.fromJson(heroi.toJson());
      expect(restaurado, heroi);
      expect(restaurado.hashCode, heroi.hashCode);

      final jsonAntigo = Map<String, dynamic>.from(heroi.toJson())
        ..remove('bonusCuraFogueira')
        ..remove('reducaoRecarga')
        ..remove('bonusDomar');
      final antigo = Heroi.fromJson(jsonAntigo);
      expect(antigo.bonusCuraFogueira, 0);
      expect(antigo.reducaoRecarga, 0);
      expect(antigo.bonusDomar, 0);
    });
  });

  group('registrarOuro, registrarLendario e registrarFim', () {
    test('registrarOuro soma apenas valores positivos', () {
      const inicial = Meta(ouro: 10);
      final somada = registrarOuro(inicial, 25);
      expect(somada.ouro, 35);

      expect(registrarOuro(somada, 0), somada);
      expect(registrarOuro(somada, -15), somada);
    });

    test('registrarLendario cataloga lendários sem duplicar e ignora outras raridades', () {
      var meta = const Meta.inicial();
      final lendarioA = _criarItem(
        id: 'lend_a',
        raridade: Raridade.lendario,
        efeito: EfeitoItem.rouboVida,
        nome: 'Presa Carmesim',
      );
      final lendarioB = _criarItem(
        id: 'lend_b',
        raridade: Raridade.lendario,
        efeito: EfeitoItem.sorte,
        nome: 'Dado Dourado',
      );

      meta = registrarLendario(
        meta,
        lendarioA,
        dataIso: '2026-11-19T10:00:00Z',
      );
      expect(meta.codex, hasLength(1));
      expect(meta.codex.first.id, 'lend_a');
      expect(meta.codex.first.nome, 'Presa Carmesim');
      expect(meta.codex.first.efeito, EfeitoItem.rouboVida);
      expect(meta.codex.first.dataIso, '2026-11-19T10:00:00Z');

      // Mesmo nome com id diferente ou variação de caixa/espaço não duplica.
      final mesmoNomeOutroId = _criarItem(
        id: 'lend_a_duplicado',
        raridade: Raridade.lendario,
        efeito: EfeitoItem.queimar,
        nome: '  presa carmesim  ',
      );
      meta = registrarLendario(
        meta,
        mesmoNomeOutroId,
        dataIso: '2026-11-20T10:00:00Z',
      );
      expect(meta.codex, hasLength(1));

      // Outro lendário é adicionado.
      meta = registrarLendario(meta, lendarioB);
      expect(meta.codex, hasLength(2));
      expect(meta.codex.last.id, 'lend_b');
      expect(meta.codex.last.dataIso, '');

      // Persiste ida e volta em JSON sem perder entradas do Codex.
      final restaurada = Meta.fromJson(meta.toJson());
      expect(restaurada.codex, meta.codex);

      // Itens não lendários são ignorados.
      for (final raridade in [
        Raridade.comum,
        Raridade.incomum,
        Raridade.raro,
        Raridade.epico,
      ]) {
        final naoLendario = _criarItem(
          id: 'nao_${raridade.name}',
          raridade: raridade,
          efeito: EfeitoItem.queimar,
        );
        final apos = registrarLendario(
          meta,
          naoLendario,
          dataIso: '2026-11-19',
        );
        expect(apos.codex, hasLength(2));
      }
    });

    test('registrarFim atualiza recorde de andar, partidas, vitórias e melhor feitiço', () {
      var meta = const Meta.inicial();

      meta = registrarFim(
        meta,
        const ResumoFim(
          andarAlcancado: 5,
          vitoria: false,
          melhorFeiticoNome: 'Chuva de brasas',
          melhorFeiticoEstrelas: 3,
        ),
      );
      expect(meta.recorde.maiorAndar, 5);
      expect(meta.recorde.partidasJogadas, 1);
      expect(meta.recorde.vitorias, 0);
      expect(meta.recorde.melhorFeiticoNome, 'Chuva de brasas');
      expect(meta.recorde.melhorFeiticoEstrelas, 3);

      // Empate em estrelas ou andar menor não sobrescrevem o recorde anterior.
      meta = registrarFim(
        meta,
        const ResumoFim(
          andarAlcancado: 3,
          vitoria: false,
          melhorFeiticoNome: 'Sopro gélido',
          melhorFeiticoEstrelas: 3,
        ),
      );
      expect(meta.recorde.maiorAndar, 5);
      expect(meta.recorde.partidasJogadas, 2);
      expect(meta.recorde.vitorias, 0);
      expect(meta.recorde.melhorFeiticoNome, 'Chuva de brasas');
      expect(meta.recorde.melhorFeiticoEstrelas, 3);

      // Vitória no andar 8 com feitiço melhor atualiza tudo.
      meta = registrarFim(
        meta,
        const ResumoFim(
          andarAlcancado: 8,
          vitoria: true,
          melhorFeiticoNome: 'Tempestade prismática',
          melhorFeiticoEstrelas: 5,
        ),
      );
      expect(meta.recorde.maiorAndar, 8);
      expect(meta.recorde.partidasJogadas, 3);
      expect(meta.recorde.vitorias, 1);
      expect(meta.recorde.melhorFeiticoNome, 'Tempestade prismática');
      expect(meta.recorde.melhorFeiticoEstrelas, 5);

      // Partida sem feitiços preserva o recorde de feitiço.
      meta = registrarFim(
        meta,
        const ResumoFim(andarAlcancado: 6, vitoria: false),
      );
      expect(meta.recorde.maiorAndar, 8);
      expect(meta.recorde.partidasJogadas, 4);
      expect(meta.recorde.vitorias, 1);
      expect(meta.recorde.melhorFeiticoNome, 'Tempestade prismática');
      expect(meta.recorde.melhorFeiticoEstrelas, 5);
    });

    test('ResumoFim implementa igualdade por valor', () {
      const a = ResumoFim(
        andarAlcancado: 8,
        vitoria: true,
        melhorFeiticoNome: 'Fagulha',
        melhorFeiticoEstrelas: 4,
      );
      const b = ResumoFim(
        andarAlcancado: 8,
        vitoria: true,
        melhorFeiticoNome: 'Fagulha',
        melhorFeiticoEstrelas: 4,
      );
      const c = ResumoFim(andarAlcancado: 7, vitoria: false);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });
  });
}
