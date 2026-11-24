import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/modelos/status.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';

ConteudoMonstro _conteudoMonstro({String nome = 'Goblin de Cinzas'}) {
  return ConteudoMonstro(
    nome: nome,
    descricao: 'Um batedor coberto de fuligem.',
    personalidade: 'Arisco',
    aparencia: const AparenciaMonstro(
      corpo: CorpoMonstro.a,
      cor: CorMonstro.verde,
      olhos: OlhosMonstro.angryRed,
      boca: BocaMonstro.a,
      bracos: BracosMonstro.a,
      pernas: PernasMonstro.a,
      chifres: ChifresMonstro.hornSmall,
    ),
    elemento: Elemento.fogo,
    fraqueza: Elemento.gelo,
    falaEntrada: 'Ninguém passa por aqui!',
    falaDerrota: 'Minhas brasas se apagaram...',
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
  group('criação e início de combate', () {
    test('criarMonstro usa fórmulas de Regras por andar', () {
      final conteudo = _conteudoMonstro();
      final andar1 = criarMonstro(conteudo, 1);
      final andar7 = criarMonstro(conteudo, 7);

      expect(andar1.pv, Regras.pvMonstro(1));
      expect(andar1.pvMax, Regras.pvMonstro(1));
      expect(andar1.atq, Regras.atqMonstro(1));
      expect(andar1.def, Regras.defMonstro(1));
      expect(andar1.ehChefe, isFalse);

      expect(andar7.pv, 36);
      expect(andar7.pvMax, 36);
      expect(andar7.atq, 9);
      expect(andar7.def, 2);
    });

    test('iniciarCombate configura estado inicial imutável', () {
      const heroi = Heroi.inicial();
      final monstro = criarMonstro(_conteudoMonstro(), 1);
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 1,
        feiticosRestantes: 2,
      );

      expect(estado.heroi, heroi);
      expect(estado.monstro, monstro);
      expect(estado.andar, 1);
      expect(estado.turno, 1);
      expect(estado.log, isEmpty);
      expect(estado.resultado, ResultadoCombate.emAndamento);
      expect(estado.defendendo, isFalse);
      expect(estado.feiticosRestantes, 2);
    });
  });

  group('dano mínimo e ataque básico', () {
    test('dano mínimo é 1 no monstro mesmo com DEF muito alta', () {
      const heroi = Heroi.inicial();
      final monstro = criarMonstro(_conteudoMonstro(), 1).copyWith(def: 999);
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 1,
        feiticosRestantes: 1,
      );

      final resultado = atacar(estado, Rng(42));
      final eventoDano = resultado.eventos.firstWhere(
        (e) => e.tipo == TipoEventoCombate.danoNoMonstro,
      );

      expect(eventoDano.valor, Regras.danoMinimo);
      expect(resultado.estado.monstro.pv, monstro.pv - Regras.danoMinimo);
    });

    test('dano mínimo do monstro é 1 mesmo com DEF do herói muito alta', () {
      final heroi = _heroi(pv: 30, defBase: 999);
      final monstro = criarMonstro(_conteudoMonstro(), 1);
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 1,
        feiticosRestantes: 1,
      );

      final resultado = turnoMonstro(estado, Rng(42));
      final eventoDano = resultado.eventos.firstWhere(
        (e) => e.tipo == TipoEventoCombate.danoNoHeroi,
      );

      expect(eventoDano.valor, Regras.danoMinimo);
      expect(resultado.estado.heroi.pv, 30 - Regras.danoMinimo);
    });

    test(
      'derrotar monstro encerra combate com vitória e emite morteMonstro',
      () {
        final heroi = _heroi(pv: 30, atqBase: 20);
        final monstro = criarMonstro(_conteudoMonstro(), 1).copyWith(pv: 5);
        final estado = iniciarCombate(
          heroi: heroi,
          monstro: monstro,
          andar: 1,
          feiticosRestantes: 1,
        );

        final resultado = atacar(estado, Rng(7));

        expect(resultado.estado.resultado, ResultadoCombate.vitoria);
        expect(resultado.estado.monstro.pv, 0);
        expect(
          resultado.eventos.map((e) => e.tipo),
          containsAllInOrder([
            TipoEventoCombate.danoNoMonstro,
            TipoEventoCombate.morteMonstro,
          ]),
        );
        expect(
          resultado.eventos.any((e) => e.tipo == TipoEventoCombate.danoNoHeroi),
          isFalse,
        );

        final aposFim = atacar(resultado.estado, Rng(7));
        expect(aposFim.eventos, isEmpty);
        expect(aposFim.estado, resultado.estado);
      },
    );
  });

  group('defender', () {
    test(
      'cura 1 PV, reduz próximo golpe pela metade (floor) e vale só 1 vez',
      () {
        final sementeD6Cinco = _encontrarSementeParaD6(5);
        final heroi = _heroi(pv: 20);
        // atq 4 + d6(5) - 3 - def(1) = 5 de dano bruto -> metade floor = 2.
        final monstro = criarMonstro(_conteudoMonstro(), 2).copyWith(atq: 4);
        final estado = iniciarCombate(
          heroi: heroi,
          monstro: monstro,
          andar: 2,
          feiticosRestantes: 1,
        );

        final defesa = defender(estado);
        expect(defesa.estado.defendendo, isTrue);
        expect(defesa.estado.heroi.pv, 21);
        expect(
          defesa.eventos.map((e) => e.tipo),
          containsAllInOrder([
            TipoEventoCombate.defesa,
            TipoEventoCombate.cura,
          ]),
        );

        final primeiroGolpe = turnoMonstro(defesa.estado, Rng(sementeD6Cinco));
        expect(primeiroGolpe.estado.defendendo, isFalse);
        expect(primeiroGolpe.estado.heroi.pv, 21 - 2);

        final segundoGolpe = turnoMonstro(
          primeiroGolpe.estado,
          Rng(sementeD6Cinco),
        );
        expect(segundoGolpe.estado.heroi.pv, 19 - 5);
      },
    );

    test('executarDefender não excede pvMax e dispara turno do monstro', () {
      final sementeD6Cinco = _encontrarSementeParaD6(5);
      const heroi = Heroi.inicial();
      final monstro = criarMonstro(_conteudoMonstro(), 2).copyWith(atq: 4);
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 2,
        feiticosRestantes: 1,
      );

      final resultado = executarDefender(estado, Rng(sementeD6Cinco));

      expect(resultado.estado.heroi.pv, 30 - 2);
      expect(resultado.estado.defendendo, isFalse);
      expect(resultado.estado.turno, 2);
      expect(
        resultado.eventos.any((e) => e.tipo == TipoEventoCombate.cura),
        isFalse,
      );
      expect(
        resultado.eventos.map((e) => e.tipo),
        containsAllInOrder([
          TipoEventoCombate.defesa,
          TipoEventoCombate.danoNoHeroi,
        ]),
      );
    });
  });

  group('status em combate', () {
    test('queimando causa 3 ticks no início do turno do monstro e expira', () {
      final heroi = _heroi(pv: 100, pvBase: 100, defBase: 20);
      final monstro = criarMonstro(_conteudoMonstro(), 5);
      final inicial = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 5,
        feiticosRestantes: 1,
      );

      final aplicado = aplicarStatus(
        inicial,
        status: const StatusAtivo(
          tipo: TipoStatus.queimando,
          valor: 3,
          turnosRestantes: Regras.turnosQueimando,
        ),
        noMonstro: true,
      );
      expect(aplicado.eventos.single.tipo, TipoEventoCombate.statusAplicado);

      final t1 = turnoMonstro(aplicado.estado, Rng(1));
      expect(t1.estado.monstro.pv, monstro.pv - 3);
      expect(
        t1.eventos.any((e) => e.tipo == TipoEventoCombate.statusTick),
        isTrue,
      );
      expect(
        t1.eventos.any((e) => e.tipo == TipoEventoCombate.statusExpirou),
        isFalse,
      );

      final t2 = turnoMonstro(t1.estado, Rng(1));
      expect(t2.estado.monstro.pv, monstro.pv - 6);
      expect(
        t2.eventos.any((e) => e.tipo == TipoEventoCombate.statusExpirou),
        isFalse,
      );

      final t3 = turnoMonstro(t2.estado, Rng(1));
      expect(t3.estado.monstro.pv, monstro.pv - 9);
      expect(t3.estado.monstro.status, isEmpty);
      expect(
        t3.eventos.any(
          (e) =>
              e.tipo == TipoEventoCombate.statusExpirou &&
              e.status == TipoStatus.queimando,
        ),
        isTrue,
      );

      final t4 = turnoMonstro(t3.estado, Rng(1));
      expect(t4.estado.monstro.pv, monstro.pv - 9);
      expect(
        t4.eventos.any((e) => e.tipo == TipoEventoCombate.statusTick),
        isFalse,
      );
    });

    test('morte por queimadura encerra combate antes do monstro atacar', () {
      const heroi = Heroi.inicial();
      final monstro = criarMonstro(_conteudoMonstro(), 1).copyWith(pv: 2);
      final estado = aplicarStatus(
        iniciarCombate(
          heroi: heroi,
          monstro: monstro,
          andar: 1,
          feiticosRestantes: 1,
        ),
        status: const StatusAtivo(
          tipo: TipoStatus.queimando,
          valor: 2,
          turnosRestantes: 3,
        ),
        noMonstro: true,
      ).estado;

      final resultado = turnoMonstro(estado, Rng(10));

      expect(resultado.estado.resultado, ResultadoCombate.vitoria);
      expect(resultado.estado.monstro.pv, 0);
      expect(resultado.estado.heroi.pv, 30);
      expect(
        resultado.eventos.any((e) => e.tipo == TipoEventoCombate.danoNoHeroi),
        isFalse,
      );
      expect(
        resultado.eventos.map((e) => e.tipo),
        containsAllInOrder([
          TipoEventoCombate.statusTick,
          TipoEventoCombate.morteMonstro,
        ]),
      );
    });

    test('atordoado pula 1 turno e 2 turnos com potência forte', () {
      const heroi = Heroi.inicial();
      final monstro = criarMonstro(_conteudoMonstro(), 4);
      final base = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 4,
        feiticosRestantes: 1,
      );

      // 1 turno
      final comAtordoar1 = aplicarStatus(
        base,
        status: const StatusAtivo(
          tipo: TipoStatus.atordoado,
          turnosRestantes: Regras.turnosAtordoado,
        ),
        noMonstro: true,
      ).estado;

      final pulo1 = turnoMonstro(comAtordoar1, Rng(5));
      expect(pulo1.estado.heroi.pv, 30);
      expect(pulo1.estado.monstro.status, isEmpty);
      expect(
        pulo1.eventos.map((e) => e.tipo),
        containsAllInOrder([
          TipoEventoCombate.atordoadoPulou,
          TipoEventoCombate.statusExpirou,
        ]),
      );

      final ataqueDepois = turnoMonstro(pulo1.estado, Rng(5));
      expect(ataqueDepois.estado.heroi.pv, lessThan(30));

      // 2 turnos (forte)
      final comAtordoar2 = aplicarStatus(
        base,
        status: const StatusAtivo(
          tipo: TipoStatus.atordoado,
          turnosRestantes: Regras.turnosAtordoadoForte,
        ),
        noMonstro: true,
      ).estado;

      final forteT1 = turnoMonstro(comAtordoar2, Rng(5));
      expect(forteT1.estado.heroi.pv, 30);
      expect(forteT1.estado.monstro.status.single.turnosRestantes, 1);

      final forteT2 = turnoMonstro(forteT1.estado, Rng(5));
      expect(forteT2.estado.heroi.pv, 30);
      expect(forteT2.estado.monstro.status, isEmpty);

      final forteT3 = turnoMonstro(forteT2.estado, Rng(5));
      expect(forteT3.estado.heroi.pv, lessThan(30));
    });

    test('enfraquecido reduz ATQ do monstro por 2 turnos e depois expira', () {
      final sementeD6Quatro = _encontrarSementeParaD6(4);
      final heroi = _heroi(pv: 50, pvBase: 50);
      // ATQ 10 -> enfraquecido = round(10 * 0.6) = 6 -> 6 + 4 - 3 - 1 = 6 de dano.
      // Sem enfraquecido -> 10 + 4 - 3 - 1 = 10 de dano.
      final monstro = criarMonstro(_conteudoMonstro(), 6).copyWith(atq: 10);
      final inicial = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 6,
        feiticosRestantes: 1,
      );
      final enfraquecido = aplicarStatus(
        inicial,
        status: const StatusAtivo(
          tipo: TipoStatus.enfraquecido,
          turnosRestantes: Regras.turnosEnfraquecido,
        ),
        noMonstro: true,
      ).estado;

      final t1 = turnoMonstro(enfraquecido, Rng(sementeD6Quatro));
      expect(t1.estado.heroi.pv, 50 - 6);
      expect(t1.estado.monstro.status.single.turnosRestantes, 1);

      final t2 = turnoMonstro(t1.estado, Rng(sementeD6Quatro));
      expect(t2.estado.heroi.pv, 44 - 6);
      expect(t2.estado.monstro.status, isEmpty);
      expect(
        t2.eventos.any(
          (e) =>
              e.tipo == TipoEventoCombate.statusExpirou &&
              e.status == TipoStatus.enfraquecido,
        ),
        isTrue,
      );

      final t3 = turnoMonstro(t2.estado, Rng(sementeD6Quatro));
      expect(t3.estado.heroi.pv, 38 - 10);
    });

    test(
      'pulo por atordoamento consome enfraquecido e preserva defendendo',
      () {
        final sementeD6Quatro = _encontrarSementeParaD6(4);
        final heroi = _heroi(pv: 40, pvBase: 40);
        // Sem enfraquecido: ATQ 8 + d6(4) - 3 - def(1) = 8 -> defendendo = 4.
        final monstro = criarMonstro(_conteudoMonstro(), 6).copyWith(atq: 8);
        var estado = iniciarCombate(
          heroi: heroi,
          monstro: monstro,
          andar: 6,
          feiticosRestantes: 1,
        );
        estado = aplicarStatus(
          estado,
          status: const StatusAtivo(
            tipo: TipoStatus.atordoado,
            turnosRestantes: 1,
          ),
          noMonstro: true,
        ).estado;
        estado = aplicarStatus(
          estado,
          status: const StatusAtivo(
            tipo: TipoStatus.enfraquecido,
            turnosRestantes: 1,
          ),
          noMonstro: true,
        ).estado;

        final aposDefesaEPulo = executarDefender(estado, Rng(sementeD6Quatro));
        expect(aposDefesaEPulo.estado.monstro.status, isEmpty);
        expect(aposDefesaEPulo.estado.defendendo, isTrue);
        expect(aposDefesaEPulo.estado.heroi.pv, 40);

        // Próximo golpe ainda cai pela metade e sem enfraquecido (8 ~/ 2 = 4).
        final proximoGolpe = turnoMonstro(
          aposDefesaEPulo.estado,
          Rng(sementeD6Quatro),
        );
        expect(proximoGolpe.estado.defendendo, isFalse);
        expect(proximoGolpe.estado.heroi.pv, 40 - 4);
      },
    );

    test('escudo absorve dano antes da vida e remove ao zerar', () {
      final sementeD6Quatro = _encontrarSementeParaD6(4);
      final heroi = _heroi(pv: 30);
      // ATQ 8 + d6(4) - 3 - def(1) = 8 de dano.
      final monstro = criarMonstro(_conteudoMonstro(), 6).copyWith(atq: 8);
      final inicial = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 6,
        feiticosRestantes: 1,
      );

      final comEscudoAlto = aplicarStatus(
        inicial,
        status: const StatusAtivo(
          tipo: TipoStatus.escudo,
          valor: 10,
          turnosRestantes: 0,
        ),
        noMonstro: false,
      ).estado;

      final primeiroGolpe = turnoMonstro(comEscudoAlto, Rng(sementeD6Quatro));
      expect(primeiroGolpe.estado.heroi.pv, 30);
      expect(primeiroGolpe.estado.heroi.escudoAtual, 2);

      final segundoGolpe = turnoMonstro(
        primeiroGolpe.estado,
        Rng(sementeD6Quatro),
      );
      expect(segundoGolpe.estado.heroi.escudoAtual, 0);
      expect(segundoGolpe.estado.heroi.status, isEmpty);
      expect(segundoGolpe.estado.heroi.pv, 30 - 6);
      expect(
        segundoGolpe.eventos.any(
          (e) =>
              e.tipo == TipoEventoCombate.statusExpirou &&
              e.status == TipoStatus.escudo,
        ),
        isTrue,
      );
    });

    test('aplicarStatus substitui status existente do mesmo tipo', () {
      final estado = iniciarCombate(
        heroi: const Heroi.inicial(),
        monstro: criarMonstro(_conteudoMonstro(), 1),
        andar: 1,
        feiticosRestantes: 1,
      );

      final primeiro = aplicarStatus(
        estado,
        status: const StatusAtivo(
          tipo: TipoStatus.queimando,
          valor: 2,
          turnosRestantes: 1,
        ),
        noMonstro: true,
      ).estado;
      final segundo = aplicarStatus(
        primeiro,
        status: const StatusAtivo(
          tipo: TipoStatus.queimando,
          valor: 4,
          turnosRestantes: 3,
        ),
        noMonstro: true,
      ).estado;

      expect(segundo.monstro.status, hasLength(1));
      expect(segundo.monstro.status.single.valor, 4);
      expect(segundo.monstro.status.single.turnosRestantes, 3);
    });
  });

  group('poção', () {
    test('cura 50% do máximo, respeita teto pvMax e consome do inventário', () {
      final heroiFerido = _heroi(pv: 10, pocoes: 2);
      final monstro = criarMonstro(_conteudoMonstro(), 1);
      final estado = iniciarCombate(
        heroi: heroiFerido,
        monstro: monstro,
        andar: 1,
        feiticosRestantes: 1,
      );

      final res1 = usarPocao(estado);
      expect(res1.estado.heroi.pv, 25);
      expect(res1.estado.heroi.pocoes, 1);
      expect(res1.eventos.single.tipo, TipoEventoCombate.cura);
      expect(res1.eventos.single.valor, 15);

      final res2 = usarPocao(res1.estado);
      expect(res2.estado.heroi.pv, 30);
      expect(res2.estado.heroi.pocoes, 0);
      expect(res2.eventos.single.valor, 5);

      final semPocao = usarPocao(res2.estado);
      expect(semPocao.eventos, isEmpty);
      expect(semPocao.estado, res2.estado);

      final executarSemPocao = executarUsarPocao(res2.estado, Rng(1));
      expect(executarSemPocao.eventos, isEmpty);
      expect(executarSemPocao.estado, res2.estado);
    });

    test('poção usa pvMax efetivo com amuleto e arredondamento', () {
      const amuleto = Item(
        id: 'am-1',
        slot: Slot.amuleto,
        raridade: Raridade.comum,
        bonus: 2,
        nome: 'Amuleto de Musgo',
        descricao: 'Aumenta a vitalidade.',
        icone: 'amuleto',
      );
      // pvMax = 31 + 4 = 35 -> round(35 * 0.5) = 18.
      final heroi = _heroi(
        pvBase: 31,
        pv: 5,
        pocoes: 1,
        equipamento: Equipamento(amuleto: amuleto),
      );
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: criarMonstro(_conteudoMonstro(), 1),
        andar: 1,
        feiticosRestantes: 1,
      );

      final res = usarPocao(estado);
      expect(res.estado.heroi.pv, 23);
    });
  });

  group('reprodutibilidade e derrota', () {
    EstadoCombate jogarCombateCompleto(int semente) {
      final rng = Rng(semente);
      var estado = iniciarCombate(
        heroi: _heroi(pv: 30, pocoes: 1),
        monstro: criarMonstro(_conteudoMonstro(), 3),
        andar: 3,
        feiticosRestantes: 1,
      );
      estado = aplicarStatus(
        estado,
        status: const StatusAtivo(
          tipo: TipoStatus.queimando,
          valor: 2,
          turnosRestantes: 3,
        ),
        noMonstro: true,
      ).estado;

      while (estado.resultado == ResultadoCombate.emAndamento) {
        if (estado.heroi.pv <= 12 && estado.heroi.pocoes > 0) {
          estado = executarUsarPocao(estado, rng).estado;
        } else if (estado.turno % 3 == 0) {
          estado = executarDefender(estado, rng).estado;
        } else {
          estado = atacar(estado, rng).estado;
        }
      }
      return estado;
    }

    test('combate completo com semente fixa é 100% reproduzível', () {
      final execucaoA = jogarCombateCompleto(20261125);
      final execucaoB = jogarCombateCompleto(20261125);

      expect(execucaoA.resultado, isNot(ResultadoCombate.emAndamento));
      expect(execucaoA, execucaoB);
      expect(execucaoA.log, isNotEmpty);
    });

    test('morte do herói marca derrota e emite morteHeroi', () {
      final heroiFragil = _heroi(pv: 1);
      final monstro = criarMonstro(_conteudoMonstro(), 5);
      final estado = iniciarCombate(
        heroi: heroiFragil,
        monstro: monstro,
        andar: 5,
        feiticosRestantes: 1,
      );

      final resultado = turnoMonstro(estado, Rng(99));

      expect(resultado.estado.resultado, ResultadoCombate.derrota);
      expect(resultado.estado.heroi.pv, 0);
      expect(
        resultado.eventos.map((e) => e.tipo),
        containsAllInOrder([
          TipoEventoCombate.danoNoHeroi,
          TipoEventoCombate.morteHeroi,
        ]),
      );
    });
  });
}
