import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/modelos/status.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';

ConteudoChefe _conteudoChefe({
  List<String> falasFases = const [
    'Você ousa entrar na minha sala?',
    'Chega de brincadeira! Sinta minha fúria!',
    'NÃO VOU CAIR! QUEIMEM TODOS!',
  ],
}) {
  return ConteudoChefe(
    monstro: const ConteudoMonstro(
      nome: 'Lorde das Cinzas',
      descricao: 'O guardião coroado do oitavo andar.',
      personalidade: 'Implacável',
      aparencia: AparenciaMonstro(
        corpo: CorpoMonstro.c,
        cor: CorMonstro.vermelho,
        olhos: OlhosMonstro.angryRed,
        boca: BocaMonstro.c,
        bracos: BracosMonstro.c,
        pernas: PernasMonstro.c,
        chifres: ChifresMonstro.hornLarge,
      ),
      elemento: Elemento.fogo,
      fraqueza: Elemento.gelo,
      falaEntrada: 'Você ousa entrar na minha sala?',
      falaDerrota: 'As cinzas voltam ao pó...',
    ),
    falasFases: falasFases,
  );
}

int _encontrarSementeParaD6(int d6Alvo) {
  for (var semente = 0; semente < 1000; semente++) {
    if (Rng(semente).d6() == d6Alvo) {
      return semente;
    }
  }
  throw StateError('Nenhuma semente encontrada para d6 = $d6Alvo.');
}

int _encontrarSementeComSegundoD6Maior() {
  for (var semente = 0; semente < 1000; semente++) {
    final rng = Rng(semente);
    final primeiro = rng.d6();
    final segundo = rng.d6();
    if (primeiro < segundo) {
      return semente;
    }
  }
  throw StateError('Nenhuma semente encontrada com primeiro d6 < segundo d6.');
}

Heroi _heroi({
  int pv = Regras.pvInicial,
  int pvBase = Regras.pvInicial,
  int atqBase = Regras.atqInicial,
  int defBase = Regras.defInicial,
  Equipamento equipamento = const Equipamento(),
  int pocoes = 0,
}) => Heroi(
  bonusPv: pvBase - Regras.pvInicial,
  bonusAtq: atqBase - Regras.atqInicial,
  bonusDef: defBase - Regras.defInicial,
  equipamento: equipamento,
  pocoes: pocoes,
).copyWith(pv: pv);

void main() {
  group('criarChefe', () {
    test('calcula atributos do andar 8 com multiplicadores e falas', () {
      final conteudo = _conteudoChefe();
      final chefe = criarChefe(conteudo);

      expect(chefe.conteudo, conteudo.monstro);
      final pvEsperado =
          (Regras.pvMonstro(Regras.andarChefe) * Regras.multPvChefe).round();
      expect(chefe.pv, pvEsperado);
      expect(chefe.pvMax, pvEsperado);
      expect(chefe.elemento, conteudo.elemento);
      expect(chefe.atq, 12);
      expect(chefe.def, 2);
      expect(chefe.ehChefe, isTrue);
      expect(chefe.fase, Regras.faseInicial);
      expect(chefe.falasChefe, conteudo.falasFases);
    });
  });

  group('transições de fase do chefe', () {
    test('cruzar 60% emite trocaFase(2) uma vez, aplica +1 ATQ e não reemite acima de 25%', () {
      final sementeD6Tres = _encontrarSementeParaD6(3);
      final conteudo = _conteudoChefe();
      // Chefe com 65 PV (fase 1, DEF 2). Herói ATQ 7 + d6(3) - 2 = 8 dano -> PV 57 (<= 60%).
      final chefe = criarChefe(conteudo).copyWith(pv: 65);
      final heroi = _heroi(pv: 100, pvBase: 100, atqBase: 7);
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: chefe,
        andar: Regras.andarChefe,
        feiticosRestantes: 1,
      );

      final golpe1 = atacar(estado, Rng(sementeD6Tres));
      final trocas1 = golpe1.eventos
          .where((e) => e.tipo == TipoEventoCombate.trocaFase)
          .toList();

      expect(golpe1.estado.monstro.pv, 57);
      expect(golpe1.estado.monstro.fase, Regras.fase2);
      expect(golpe1.estado.monstro.atq, 13);
      expect(trocas1, hasLength(1));
      expect(trocas1.single.fase, Regras.fase2);
      expect(trocas1.single.descricao, conteudo.falasFases[1]);

      // Segundo golpe leva de 57 -> 49 (ainda acima de 25%): não reemite trocaFase(2).
      final golpe2 = atacar(golpe1.estado, Rng(sementeD6Tres));
      final trocas2 = golpe2.eventos
          .where((e) => e.tipo == TipoEventoCombate.trocaFase)
          .toList();

      expect(golpe2.estado.monstro.pv, 49);
      expect(golpe2.estado.monstro.fase, Regras.fase2);
      expect(golpe2.estado.monstro.atq, 13);
      expect(trocas2, isEmpty);
    });

    test('cruzar 25% emite trocaFase(3), aplica +2 ATQ total e rola d6 duas vezes ficando com o maior', () {
      final sementeD6Dois = _encontrarSementeParaD6(2);
      final conteudo = _conteudoChefe();
      // Chefe já em fase 2 (ATQ 13, PV 30, DEF 2).
      // Herói ATQ 7 + d6(2) - 2 = 7 dano -> PV 23 (<= 25%).
      final chefeFase2 = criarChefe(conteudo)
          .copyWith(pv: 30, fase: Regras.fase2, atq: 13);
      final heroi = _heroi(pv: 100, pvBase: 100, atqBase: 7);
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: chefeFase2,
        andar: Regras.andarChefe,
        feiticosRestantes: 1,
      );

      final golpe = atacar(estado, Rng(sementeD6Dois));
      final trocas = golpe.eventos
          .where((e) => e.tipo == TipoEventoCombate.trocaFase)
          .toList();

      expect(golpe.estado.monstro.pv, 23);
      expect(golpe.estado.monstro.fase, Regras.fase3);
      expect(golpe.estado.monstro.atq, 14);
      expect(trocas, hasLength(1));
      expect(trocas.single.fase, Regras.fase3);
      expect(trocas.single.descricao, conteudo.falasFases[2]);

      // Prova determinística da rolagem dupla na fase 3: primeiro d6 < segundo d6.
      final sementeDupla = _encontrarSementeComSegundoD6Maior();
      final previewRng = Rng(sementeDupla);
      final d6Primeiro = previewRng.d6();
      final d6Segundo = previewRng.d6();
      expect(d6Primeiro, lessThan(d6Segundo));

      final estadoFase3 = iniciarCombate(
        heroi: _heroi(pv: 100, pvBase: 100),
        monstro: golpe.estado.monstro,
        andar: Regras.andarChefe,
        feiticosRestantes: 1,
      );
      final rngTurno = Rng(sementeDupla);
      final turno = turnoMonstro(estadoFase3, rngTurno);

      // Dano esperado usando o maior d6 (d6Segundo): ATQ(14) + d6Segundo - DEF(1).
      final danoEsperado = 14 + d6Segundo - estadoFase3.heroi.defEfetiva;
      final danoComPrimeiro = 14 + d6Primeiro - estadoFase3.heroi.defEfetiva;
      expect(danoEsperado, greaterThan(danoComPrimeiro));

      final eventoDano = turno.eventos.firstWhere(
        (e) => e.tipo == TipoEventoCombate.danoNoHeroi,
      );
      expect(eventoDano.valor, danoEsperado);
      expect(turno.estado.heroi.pv, 100 - danoEsperado);
      expect(rngTurno.avancos, greaterThanOrEqualTo(Regras.rolagensD6Fase3));
    });

    test('elemento do chefe muda 1 passo no anel em cada fase', () {
      final chefe = criarChefe(_conteudoChefe());
      expect(chefe.elemento, Elemento.fogo);

      final fase2 = verificarTrocaFaseChefe(
        chefe.copyWith(pv: (chefe.pvMax * Regras.limiarFase2).floor()),
      );
      expect(fase2.monstro.fase, Regras.fase2);
      expect(fase2.monstro.elemento, Elemento.gelo);

      final fase3 = verificarTrocaFaseChefe(
        fase2.monstro.copyWith(pv: (chefe.pvMax * Regras.limiarFase3).floor()),
      );
      expect(fase3.monstro.fase, Regras.fase3);
      expect(fase3.monstro.elemento, Elemento.terra);
    });

    test('golpe único de 70% para 20% emite trocaFase(2) e trocaFase(3) em ordem e ATQ vai para 14', () {
      final sementeD6Quatro = _encontrarSementeParaD6(4);
      final conteudo = _conteudoChefe();
      // Chefe com 70 PV (fase 1, ATQ 12, DEF 2).
      // Herói ATQ 48 + d6(4) - 2 = 50 dano -> PV 20 (cruza 60% e 25% no mesmo golpe).
      final chefe = criarChefe(conteudo).copyWith(pv: 70);
      final heroi = _heroi(pv: 100, pvBase: 100, atqBase: 48);
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: chefe,
        andar: Regras.andarChefe,
        feiticosRestantes: 1,
      );

      final golpe = atacar(estado, Rng(sementeD6Quatro));
      final trocas = golpe.eventos
          .where((e) => e.tipo == TipoEventoCombate.trocaFase)
          .toList();

      expect(golpe.estado.monstro.pv, 20);
      expect(golpe.estado.monstro.fase, Regras.fase3);
      expect(golpe.estado.monstro.atq, 14);
      expect(trocas.map((e) => e.fase), [Regras.fase2, Regras.fase3]);
      expect(trocas[0].descricao, conteudo.falasFases[1]);
      expect(trocas[1].descricao, conteudo.falasFases[2]);
    });

    test('monotonicidade: fase nunca volta nem reemite mesmo com PV acima do limiar', () {
      final conteudo = _conteudoChefe();
      final chefeFase2Alto = criarChefe(conteudo)
          .copyWith(pv: 90, fase: Regras.fase2, atq: 13);
      final res2 = verificarTrocaFaseChefe(chefeFase2Alto);
      expect(res2.monstro.fase, Regras.fase2);
      expect(res2.monstro.atq, 13);
      expect(res2.eventos, isEmpty);

      final chefeFase3Alto = criarChefe(conteudo)
          .copyWith(pv: 95, fase: Regras.fase3, atq: 14);
      final res3 = verificarTrocaFaseChefe(chefeFase3Alto);
      expect(res3.monstro.fase, Regras.fase3);
      expect(res3.monstro.atq, 14);
      expect(res3.eventos, isEmpty);

      // Mesmo levando dano que mantém PV acima de 25%, fase 3 não regride nem reemite.
      final estado = iniciarCombate(
        heroi: _heroi(pv: 100, pvBase: 100),
        monstro: chefeFase3Alto,
        andar: Regras.andarChefe,
        feiticosRestantes: 1,
      );
      final aposAtaque = atacar(estado, Rng(1));
      expect(aposAtaque.estado.monstro.fase, Regras.fase3);
      expect(aposAtaque.estado.monstro.atq, 14);
      expect(
        aposAtaque.eventos.any((e) => e.tipo == TipoEventoCombate.trocaFase),
        isFalse,
      );
    });

    test('tick de queimando que cruza limiar dispara trocaFase', () {
      final conteudo = _conteudoChefe();
      final chefe = criarChefe(conteudo).copyWith(pv: 61);
      final base = iniciarCombate(
        heroi: _heroi(pv: 100, pvBase: 100),
        monstro: chefe,
        andar: Regras.andarChefe,
        feiticosRestantes: 1,
      );
      final queimando = aplicarStatus(
        base,
        status: const StatusAtivo(
          tipo: TipoStatus.queimando,
          valor: 3,
          turnosRestantes: Regras.turnosQueimando,
        ),
        noMonstro: true,
      ).estado;

      final turno = turnoMonstro(queimando, Rng(7));
      final trocas = turno.eventos
          .where((e) => e.tipo == TipoEventoCombate.trocaFase)
          .toList();

      expect(turno.estado.monstro.pv, 58);
      expect(turno.estado.monstro.fase, Regras.fase2);
      expect(turno.estado.monstro.atq, 13);
      expect(trocas, hasLength(1));
      expect(trocas.single.fase, Regras.fase2);
      expect(
        turno.eventos.map((e) => e.tipo),
        containsAllInOrder([
          TipoEventoCombate.statusTick,
          TipoEventoCombate.trocaFase,
          TipoEventoCombate.danoNoHeroi,
        ]),
      );
    });

    test('golpe letal emite morteMonstro e vitória sem trocaFase fantasma', () {
      final conteudo = _conteudoChefe();
      // Chefe em fase 1 com 70 PV sofre dano letal em um golpe.
      final chefe = criarChefe(conteudo).copyWith(pv: 70);
      final heroi = _heroi(pv: 100, pvBase: 100, atqBase: 200);
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: chefe,
        andar: Regras.andarChefe,
        feiticosRestantes: 1,
      );

      final golpeFatal = atacar(estado, Rng(3));

      expect(golpeFatal.estado.resultado, ResultadoCombate.vitoria);
      expect(golpeFatal.estado.monstro.pv, 0);
      expect(
        golpeFatal.eventos.any((e) => e.tipo == TipoEventoCombate.trocaFase),
        isFalse,
      );
      expect(
        golpeFatal.eventos.map((e) => e.tipo),
        containsAllInOrder([
          TipoEventoCombate.danoNoMonstro,
          TipoEventoCombate.morteMonstro,
        ]),
      );

      // Também não emite trocaFase quando queimadura mata o chefe.
      final chefeQueimando = aplicarStatus(
        iniciarCombate(
          heroi: _heroi(pv: 100, pvBase: 100),
          monstro: criarChefe(conteudo).copyWith(pv: 3),
          andar: Regras.andarChefe,
          feiticosRestantes: 1,
        ),
        status: const StatusAtivo(
          tipo: TipoStatus.queimando,
          valor: 5,
          turnosRestantes: 2,
        ),
        noMonstro: true,
      ).estado;
      final mortePorFogo = turnoMonstro(chefeQueimando, Rng(3));
      expect(mortePorFogo.estado.resultado, ResultadoCombate.vitoria);
      expect(
        mortePorFogo.eventos.any((e) => e.tipo == TipoEventoCombate.trocaFase),
        isFalse,
      );
      expect(
        mortePorFogo.eventos.map((e) => e.tipo),
        containsAllInOrder([
          TipoEventoCombate.statusTick,
          TipoEventoCombate.morteMonstro,
        ]),
      );
    });

    test('usa descrição padrão quando falasChefe está vazia e ignora monstros comuns', () {
      final chefeSemFalas = criarChefe(_conteudoChefe(falasFases: const []))
          .copyWith(pv: 50);
      final resChefe = verificarTrocaFaseChefe(chefeSemFalas);
      expect(resChefe.eventos.single.fase, Regras.fase2);
      expect(
        resChefe.eventos.single.descricao,
        'Lorde das Cinzas entrou na fase 2.',
      );

      final monstroComum = criarMonstro(
        _conteudoChefe().monstro,
        4,
      ).copyWith(pv: 1);
      final resComum = verificarTrocaFaseChefe(monstroComum);
      expect(resComum.eventos, isEmpty);
      expect(resComum.monstro, monstroComum);
    });
  });
}
