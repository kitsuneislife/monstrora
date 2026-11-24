import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/monstro.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/modelos/status.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';

const ConteudoMonstro _monstroPadrao = ConteudoMonstro(
  nome: 'Goblin das Brasas',
  descricao: 'Um goblin inquieto com olhos brilhantes.',
  personalidade: 'Arisco',
  aparencia: AparenciaMonstro(
    corpo: CorpoMonstro.a,
    cor: CorMonstro.verde,
    olhos: OlhosMonstro.angryRed,
    boca: BocaMonstro.a,
    bracos: BracosMonstro.a,
    pernas: PernasMonstro.a,
  ),
  elemento: Elemento.fogo,
  fraqueza: Elemento.gelo,
  falaEntrada: 'Hora de lutar!',
  falaDerrota: 'Não pode ser...',
);

const ConteudoChefe _chefePadrao = ConteudoChefe(
  monstro: ConteudoMonstro(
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
  falasFases: [
    'Você ousa entrar na minha sala?',
    'Chega de brincadeira! Sinta minha fúria!',
    'NÃO VOU CAIR! QUEIMEM TODOS!',
  ],
);

Item _item({
  required Slot slot,
  required EfeitoItem efeito,
  int bonus = 0,
  String id = 'item-teste',
}) {
  return Item(
    id: id,
    slot: slot,
    raridade: Raridade.epico,
    bonus: bonus,
    efeitoEspecial: efeito,
    nome: 'Relíquia de ${efeito.name}',
    descricao: 'Item de teste para o efeito ${efeito.name}.',
    icone: 'espada',
  );
}

int _encontrarSementeParaChanceAposD6(
  double probabilidade, {
  required bool esperado,
}) {
  for (var semente = 0; semente < 10000; semente++) {
    final rng = Rng(semente);
    rng.d6();
    if (rng.chance(probabilidade) == esperado) {
      return semente;
    }
  }
  throw StateError(
    'Nenhuma semente encontrada para chance($probabilidade) == $esperado.',
  );
}

int _encontrarSementeParaD6(int d6Alvo) {
  for (var semente = 0; semente < 10000; semente++) {
    if (Rng(semente).d6() == d6Alvo) {
      return semente;
    }
  }
  throw StateError('Nenhuma semente encontrada para d6 == $d6Alvo.');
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
  group('EfeitoItem.queimar', () {
    test('aplica queimando (2 de dano por 3 turnos) quando ativa e dá tick no turnoMonstro', () {
      final sementeAtiva = _encontrarSementeParaChanceAposD6(
        Regras.chanceItemQueimar,
        esperado: true,
      );
      final heroi = _heroi(
        pv: 30,
        equipamento: Equipamento(
          arma: _item(slot: Slot.arma, efeito: EfeitoItem.queimar),
        ),
      );
      final monstro = criarMonstro(_monstroPadrao, 4); // 24 PV, 6 ATQ, 1 DEF
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 4,
        feiticosRestantes: 1,
      );

      final resultado = atacar(estado, Rng(sementeAtiva));

      expect(
        resultado.eventos.any(
          (e) =>
              e.tipo == TipoEventoCombate.statusAplicado &&
              e.status == TipoStatus.queimando &&
              e.valor == Regras.danoItemQueimar,
        ),
        isTrue,
      );
      expect(
        resultado.eventos.any(
          (e) =>
              e.tipo == TipoEventoCombate.statusTick &&
              e.status == TipoStatus.queimando &&
              e.valor == Regras.danoItemQueimar,
        ),
        isTrue,
      );

      final statusQueimando = resultado.estado.monstro.status.singleWhere(
        (s) => s.tipo == TipoStatus.queimando,
      );
      expect(statusQueimando.valor, Regras.danoItemQueimar);
      expect(statusQueimando.turnosRestantes, Regras.turnosItemQueimar - 1);
    });

    test('não aplica queimando quando a chance não passa', () {
      final sementeSemAtivar = _encontrarSementeParaChanceAposD6(
        Regras.chanceItemQueimar,
        esperado: false,
      );
      final heroi = _heroi(
        pv: 30,
        equipamento: Equipamento(
          arma: _item(slot: Slot.arma, efeito: EfeitoItem.queimar),
        ),
      );
      final monstro = criarMonstro(_monstroPadrao, 4);
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 4,
        feiticosRestantes: 1,
      );

      final resultado = atacar(estado, Rng(sementeSemAtivar));

      expect(
        resultado.eventos.where(
          (e) =>
              e.tipo == TipoEventoCombate.statusAplicado &&
              e.status == TipoStatus.queimando,
        ),
        isEmpty,
      );
      expect(resultado.estado.monstro.status, isEmpty);
    });
  });

  group('EfeitoItem.congelar', () {
    test('aplica atordoado por 1 turno e faz o monstro perder o ataque', () {
      final sementeAtiva = _encontrarSementeParaChanceAposD6(
        Regras.chanceItemCongelar,
        esperado: true,
      );
      final heroi = _heroi(
        pv: 30,
        equipamento: Equipamento(
          arma: _item(slot: Slot.arma, efeito: EfeitoItem.congelar),
        ),
      );
      final monstro = criarMonstro(_monstroPadrao, 4);
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 4,
        feiticosRestantes: 1,
      );

      final resultado = atacar(estado, Rng(sementeAtiva));

      expect(
        resultado.eventos.any(
          (e) =>
              e.tipo == TipoEventoCombate.statusAplicado &&
              e.status == TipoStatus.atordoado &&
              e.valor == Regras.turnosItemCongelar,
        ),
        isTrue,
      );
      expect(
        resultado.eventos.any(
          (e) => e.tipo == TipoEventoCombate.atordoadoPulou,
        ),
        isTrue,
      );
      expect(
        resultado.eventos.where((e) => e.tipo == TipoEventoCombate.danoNoHeroi),
        isEmpty,
      );
      expect(resultado.estado.heroi.pv, 30);
    });
  });

  group('EfeitoItem.rouboVida', () {
    test('cura 20% do dano causado, respeita mínimo 1 e limita a pvMax', () {
      final sementeD6Quatro = _encontrarSementeParaD6(4);
      // ATQ 6 + d6(4) - DEF 0 = 10 dano -> 20% = 2 cura.
      final heroi = _heroi(
        pv: 20,
        pvBase: 30,
        atqBase: 6,
        equipamento: Equipamento(
          arma: _item(slot: Slot.arma, efeito: EfeitoItem.rouboVida),
        ),
      );
      final monstro = Monstro(
        conteudo: _monstroPadrao,
        pv: 30,
        pvMax: 30,
        atq: 1,
        def: 0,
        status: const [
          StatusAtivo(tipo: TipoStatus.atordoado, turnosRestantes: 1),
        ],
      );
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 1,
        feiticosRestantes: 1,
      );

      final resultado = atacar(estado, Rng(sementeD6Quatro));
      final eventoCura = resultado.eventos.singleWhere(
        (e) => e.tipo == TipoEventoCombate.cura,
      );

      expect(eventoCura.valor, 2);
      expect(resultado.estado.heroi.pv, 22);

      // Com dano mínimo (1), 20% arredondaria para 0, mas mínimo é 1 PV.
      final monstroDefAlta = monstro.copyWith(def: 50);
      final estadoMinimo = iniciarCombate(
        heroi: heroi.copyWith(pv: 29),
        monstro: monstroDefAlta,
        andar: 1,
        feiticosRestantes: 1,
      );
      final resultadoMinimo = atacar(estadoMinimo, Rng(sementeD6Quatro));
      final eventoCuraMin = resultadoMinimo.eventos.singleWhere(
        (e) => e.tipo == TipoEventoCombate.cura,
      );
      expect(eventoCuraMin.valor, Regras.minRouboVida);
      expect(resultadoMinimo.estado.heroi.pv, 30);

      // Com PV cheio (30/30), não passa de pvMax nem emite evento de cura.
      final estadoCheio = iniciarCombate(
        heroi: heroi.copyWith(pv: 30),
        monstro: monstro,
        andar: 1,
        feiticosRestantes: 1,
      );
      final resultadoCheio = atacar(estadoCheio, Rng(sementeD6Quatro));
      expect(
        resultadoCheio.eventos.where((e) => e.tipo == TipoEventoCombate.cura),
        isEmpty,
      );
      expect(resultadoCheio.estado.heroi.pv, 30);
    });

    test('cura mesmo quando o golpe mata o monstro', () {
      final sementeD6Quatro = _encontrarSementeParaD6(4);
      // ATQ 6 + d6(4) - DEF 0 = 10 dano (mata monstro com 5 PV) -> cura 2 PV.
      final heroi = _heroi(
        pv: 15,
        pvBase: 30,
        atqBase: 6,
        equipamento: Equipamento(
          arma: _item(slot: Slot.arma, efeito: EfeitoItem.rouboVida),
        ),
      );
      final monstro = const Monstro(
        conteudo: _monstroPadrao,
        pv: 5,
        pvMax: 12,
        atq: 3,
        def: 0,
      );
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 1,
        feiticosRestantes: 1,
      );

      final resultado = atacar(estado, Rng(sementeD6Quatro));

      expect(resultado.estado.resultado, ResultadoCombate.vitoria);
      expect(resultado.estado.heroi.pv, 17);
      expect(
        resultado.eventos.any(
          (e) => e.tipo == TipoEventoCombate.cura && e.valor == 2,
        ),
        isTrue,
      );
      expect(
        resultado.eventos.any((e) => e.tipo == TipoEventoCombate.morteMonstro),
        isTrue,
      );
    });
  });

  group('EfeitoItem.espinhos', () {
    test('devolve 2 de dano ao monstro a cada golpe recebido', () {
      final semente = _encontrarSementeParaD6(3);
      final heroi = _heroi(
        pv: 30,
        equipamento: Equipamento(
          armadura: _item(slot: Slot.armadura, efeito: EfeitoItem.espinhos),
        ),
      );
      final monstro = criarMonstro(_monstroPadrao, 2); // 16 PV
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 2,
        feiticosRestantes: 1,
      );

      final resultado = turnoMonstro(estado, Rng(semente));

      expect(resultado.estado.resultado, ResultadoCombate.emAndamento);
      expect(resultado.estado.monstro.pv, monstro.pvMax - Regras.danoEspinhos);
      expect(
        resultado.eventos.any(
          (e) =>
              e.tipo == TipoEventoCombate.danoNoMonstro &&
              e.valor == Regras.danoEspinhos,
        ),
        isTrue,
      );
    });

    test('espinhos podem matar o monstro e encerrar o combate em vitória', () {
      final semente = _encontrarSementeParaD6(2);
      final heroi = _heroi(
        pv: 30,
        equipamento: Equipamento(
          armadura: _item(slot: Slot.armadura, efeito: EfeitoItem.espinhos),
        ),
      );
      final monstro = const Monstro(
        conteudo: _monstroPadrao,
        pv: 2,
        pvMax: 12,
        atq: 4,
        def: 0,
      );
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 1,
        feiticosRestantes: 1,
      );

      final resultado = turnoMonstro(estado, Rng(semente));

      expect(resultado.estado.resultado, ResultadoCombate.vitoria);
      expect(resultado.estado.monstro.pv, 0);
      expect(
        resultado.eventos.any(
          (e) =>
              e.tipo == TipoEventoCombate.danoNoMonstro &&
              e.valor == Regras.danoEspinhos,
        ),
        isTrue,
      );
      expect(
        resultado.eventos.any((e) => e.tipo == TipoEventoCombate.morteMonstro),
        isTrue,
      );
    });

    test('espinhos disparam transição de fase do chefe ao cruzar limiar', () {
      final semente = _encontrarSementeParaD6(2);
      final heroi = _heroi(
        pv: 50,
        pvBase: 50,
        equipamento: Equipamento(
          armadura: _item(slot: Slot.armadura, efeito: EfeitoItem.espinhos),
        ),
      );
      // Chefe tem pvMax = 100, limiar da fase 2 = 60. Com 61 PV, 2 de espinhos -> 59 PV.
      final chefe = criarChefe(_chefePadrao).copyWith(pv: 61);
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: chefe,
        andar: Regras.andarChefe,
        feiticosRestantes: 1,
      );

      final resultado = turnoMonstro(estado, Rng(semente));

      expect(resultado.estado.monstro.pv, 59);
      expect(resultado.estado.monstro.fase, Regras.fase2);
      expect(resultado.estado.monstro.atq, chefe.atq + Regras.bonusAtqFase2);
      expect(
        resultado.eventos.any(
          (e) =>
              e.tipo == TipoEventoCombate.trocaFase && e.fase == Regras.fase2,
        ),
        isTrue,
      );
    });
  });

  group('EfeitoItem.sorte', () {
    test('soma +1 no d6 do Atacar comparado à mesma semente sem sorte', () {
      const sementeFixa = 42;
      final monstro = criarMonstro(_monstroPadrao, 4);

      final heroiSemSorte = _heroi(
        pv: 30,
        equipamento: Equipamento(
          arma: _item(slot: Slot.arma, efeito: EfeitoItem.nenhum, bonus: 2),
        ),
      );
      final heroiComSorte = _heroi(
        pv: 30,
        equipamento: Equipamento(
          arma: _item(slot: Slot.arma, efeito: EfeitoItem.sorte, bonus: 2),
        ),
      );

      final resSem = atacar(
        iniciarCombate(
          heroi: heroiSemSorte,
          monstro: monstro,
          andar: 4,
          feiticosRestantes: 1,
        ),
        Rng(sementeFixa),
      );
      final resCom = atacar(
        iniciarCombate(
          heroi: heroiComSorte,
          monstro: monstro,
          andar: 4,
          feiticosRestantes: 1,
        ),
        Rng(sementeFixa),
      );

      final danoSem = resSem.eventos
          .firstWhere((e) => e.tipo == TipoEventoCombate.danoNoMonstro)
          .valor!;
      final danoCom = resCom.eventos
          .firstWhere((e) => e.tipo == TipoEventoCombate.danoNoMonstro)
          .valor!;

      expect(danoCom, danoSem + Regras.bonusD6Sorte);
    });
  });

  group('EfeitoItem.segundaChance', () {
    test('salva o herói uma vez com 30% do pvMax ao golpe letal e não ativa uma segunda vez', () {
      final semente = _encontrarSementeParaD6(6);
      final heroi = _heroi(
        pv: 1,
        pvBase: 30,
        equipamento: Equipamento(
          amuleto: _item(slot: Slot.amuleto, efeito: EfeitoItem.segundaChance),
        ),
      );
      final monstro = criarMonstro(_monstroPadrao, 5); // ATQ 7 -> golpe letal
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 5,
        feiticosRestantes: 1,
      );

      final primeiroGolpe = turnoMonstro(estado, Rng(semente));
      final pvEsperado = (heroi.pvMax * Regras.fracaoSegundaChance).round();

      expect(primeiroGolpe.estado.resultado, ResultadoCombate.emAndamento);
      expect(primeiroGolpe.estado.heroi.pv, pvEsperado);
      expect(primeiroGolpe.estado.heroi.segundaChanceUsada, isTrue);
      expect(
        primeiroGolpe.eventos.any(
          (e) =>
              e.tipo == TipoEventoCombate.segundaChance &&
              e.valor == pvEsperado,
        ),
        isTrue,
      );
      expect(
        primeiroGolpe.eventos.where(
          (e) => e.tipo == TipoEventoCombate.morteHeroi,
        ),
        isEmpty,
      );

      // Com segundaChanceUsada == true, novo golpe letal derrota o herói.
      final estadoSegundoGolpe = primeiroGolpe.estado.copyWith(
        heroi: primeiroGolpe.estado.heroi.copyWith(pv: 1),
      );
      final segundoGolpe = turnoMonstro(estadoSegundoGolpe, Rng(semente));

      expect(segundoGolpe.estado.resultado, ResultadoCombate.derrota);
      expect(segundoGolpe.estado.heroi.pv, 0);
      expect(
        segundoGolpe.eventos.where(
          (e) => e.tipo == TipoEventoCombate.segundaChance,
        ),
        isEmpty,
      );
      expect(
        segundoGolpe.eventos.any((e) => e.tipo == TipoEventoCombate.morteHeroi),
        isTrue,
      );
    });
  });
}
