import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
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

      expect(andar7.pv, Regras.pvMonstro(7));
      expect(andar7.pvMax, Regras.pvMonstro(7));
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
        // atq 4 + d6(5) - def(1) = 8 de dano bruto -> metade floor = 4.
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
        expect(primeiroGolpe.estado.heroi.pv, 21 - 4);

        final segundoGolpe = turnoMonstro(
          primeiroGolpe.estado.copyWith(
            intencao: const Intencao(tipo: TipoIntencao.ataque),
          ),
          Rng(sementeD6Cinco),
        );
        expect(segundoGolpe.estado.heroi.pv, 17 - 8);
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

      expect(resultado.estado.heroi.pv, 30 - 4);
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
      // ATQ 10 -> enfraquecido = round(10 * 0.6) = 6 -> 6 + 4 - 1 = 9 de dano.
      expect(t1.estado.heroi.pv, 50 - 9);
      expect(t1.estado.monstro.status.single.turnosRestantes, 1);

      final t2 = turnoMonstro(
        t1.estado.copyWith(intencao: const Intencao(tipo: TipoIntencao.ataque)),
        Rng(sementeD6Quatro),
      );
      expect(t2.estado.heroi.pv, 41 - 9);
      expect(t2.estado.monstro.status, isEmpty);
      expect(
        t2.eventos.any(
          (e) =>
              e.tipo == TipoEventoCombate.statusExpirou &&
              e.status == TipoStatus.enfraquecido,
        ),
        isTrue,
      );

      final t3 = turnoMonstro(
        t2.estado.copyWith(intencao: const Intencao(tipo: TipoIntencao.ataque)),
        Rng(sementeD6Quatro),
      );
      // Sem enfraquecido: 10 + 4 - 1 = 13 de dano.
      expect(t3.estado.heroi.pv, 32 - 13);
    });

    test(
      'pulo por atordoamento consome enfraquecido e preserva defendendo',
      () {
        final sementeD6Quatro = _encontrarSementeParaD6(4);
        final heroi = _heroi(pv: 40, pvBase: 40);
        // Sem enfraquecido: ATQ 8 + d6(4) - def(1) = 11 -> defendendo = 5.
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

        // Próximo golpe ainda cai pela metade e sem enfraquecido (11 ~/ 2 = 5).
        final proximoGolpe = turnoMonstro(
          aposDefesaEPulo.estado.copyWith(
            intencao: const Intencao(tipo: TipoIntencao.ataque),
          ),
          Rng(sementeD6Quatro),
        );
        expect(proximoGolpe.estado.defendendo, isFalse);
        expect(proximoGolpe.estado.heroi.pv, 40 - 5);
      },
    );

    test('escudo absorve dano antes da vida e remove ao zerar', () {
      final sementeD6Quatro = _encontrarSementeParaD6(4);
      final heroi = _heroi(pv: 30);
      // ATQ 8 + d6(4) - def(1) = 11 de dano.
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
          valor: 15,
          turnosRestantes: 0,
        ),
        noMonstro: false,
      ).estado;

      final primeiroGolpe = turnoMonstro(comEscudoAlto, Rng(sementeD6Quatro));
      expect(primeiroGolpe.estado.heroi.pv, 30);
      expect(primeiroGolpe.estado.heroi.escudoAtual, 4);

      final segundoGolpe = turnoMonstro(
        primeiroGolpe.estado.copyWith(
          intencao: const Intencao(tipo: TipoIntencao.ataque),
        ),
        Rng(sementeD6Quatro),
      );
      expect(segundoGolpe.estado.heroi.escudoAtual, 0);
      expect(segundoGolpe.estado.heroi.status, isEmpty);
      expect(segundoGolpe.estado.heroi.pv, 30 - 7);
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
          TipoEventoCombate.desmaio,
          TipoEventoCombate.morteHeroi,
        ]),
      );
    });
  });

  group('combate de equipe, tipos e intenção (T8.03)', () {
    test('dano com vantagem e desvantagem aplica 1,5x e 0,5x', () {
      final sementeD6Quatro = _encontrarSementeParaD6(4);
      // Criatura de fogo (ATQ 5) golpe elemental poder 12 -> round(5*12/10) + 4 - 0 = 10 base.
      const heroiFogo = Heroi(equipe: [criaturaInicialFogo]);
      final monstroGelo = criarMonstro(
        _conteudoMonstro().copyWith(elemento: Elemento.gelo),
        1,
      ).copyWith(pv: 50, pvMax: 50, def: 0);
      final monstroRaio = criarMonstro(
        _conteudoMonstro().copyWith(elemento: Elemento.raio),
        1,
      ).copyWith(pv: 50, pvMax: 50, def: 0);

      final resVantagem = golpear(
        iniciarCombate(
          heroi: heroiFogo,
          monstro: monstroGelo,
          andar: 1,
          feiticosRestantes: 1,
        ),
        1,
        Rng(sementeD6Quatro),
      );
      final danoVantagem = resVantagem.eventos
          .firstWhere((e) => e.tipo == TipoEventoCombate.danoNoMonstro)
          .valor;
      expect(danoVantagem, (10 * Regras.multVantagem).round());

      final resDesvantagem = golpear(
        iniciarCombate(
          heroi: heroiFogo,
          monstro: monstroRaio,
          andar: 1,
          feiticosRestantes: 1,
        ),
        1,
        Rng(sementeD6Quatro),
      );
      final danoDesvantagem = resDesvantagem.eventos
          .firstWhere((e) => e.tipo == TipoEventoCombate.danoNoMonstro)
          .valor;
      expect(danoDesvantagem, (10 * Regras.multDesvantagem).round());
    });

    test('trocar gasta o turno e monstro age contra a criatura que entrou', () {
      const equipe = [
        Criatura(conteudo: inicialFogo, pv: 30),
        Criatura(conteudo: inicialGelo, pv: 30),
      ];
      const heroi = Heroi(equipe: equipe, ativa: 0);
      final monstro = criarMonstro(_conteudoMonstro(), 3);
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 3,
        feiticosRestantes: 1,
      );

      final res = trocar(estado, 1, Rng(7));

      expect(res.estado.heroi.ativa, 1);
      expect(res.estado.turno, 2);
      expect(res.estado.heroi.equipe[0].pv, 30);
      expect(res.estado.heroi.equipe[1].pv, lessThan(30));
      expect(
        res.eventos.map((e) => e.tipo),
        containsAllInOrder([
          TipoEventoCombate.troca,
          TipoEventoCombate.danoNoHeroi,
        ]),
      );
    });

    test('carregar não causa dano no turno em que anuncia e solta golpe elemental no seguinte', () {
      final sementeD6Quatro = _encontrarSementeParaD6(4);
      // Criatura de gelo (fraca contra fogo) vs monstro de fogo.
      const equipe = [
        Criatura(conteudo: inicialGelo, pv: 50),
        Criatura(conteudo: inicialRaioTeste, pv: 50),
      ];
      const heroi = Heroi(equipe: equipe, ativa: 0, bonusPv: 20);
      final monstro = criarMonstro(
        _conteudoMonstro().copyWith(elemento: Elemento.fogo),
        3,
      ).copyWith(atq: 5);
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 3,
        feiticosRestantes: 1,
        intencao: const Intencao(
          tipo: TipoIntencao.carregar,
          elemento: Elemento.fogo,
        ),
      );

      // Turno 1: monstro anuncia carregar e não causa dano.
      final turnoCarga = turnoMonstro(estado, Rng(sementeD6Quatro));
      expect(turnoCarga.estado.monstroCarregando, isTrue);
      expect(turnoCarga.estado.intencao.tipo, TipoIntencao.carregar);
      expect(turnoCarga.estado.heroi.pv, 50);
      expect(
        turnoCarga.eventos.any((e) => e.tipo == TipoEventoCombate.intencao),
        isTrue,
      );
      expect(
        turnoCarga.eventos.any((e) => e.tipo == TipoEventoCombate.danoNoHeroi),
        isFalse,
      );

      // Turno 2 (sem trocar): golpe carregado (poder 18, fogo vs gelo = 1,5x).
      // base = round(5 * 18 / 10) + 4 - 1 = 12; 12 * 1.5 = 18.
      final turnoSolta = turnoMonstro(turnoCarga.estado, Rng(sementeD6Quatro));
      expect(turnoSolta.estado.monstroCarregando, isFalse);
      final danoSolta = turnoSolta.eventos
          .firstWhere((e) => e.tipo == TipoEventoCombate.danoNoHeroi)
          .valor;
      expect(danoSolta, 18);

      // Turno 2 (trocando para raio, que resiste a fogo = 0,5x): 12 * 0.5 = 6.
      final turnoComTroca = trocar(turnoCarga.estado, 1, Rng(sementeD6Quatro));
      final danoResistido = turnoComTroca.eventos
          .firstWhere((e) => e.tipo == TipoEventoCombate.danoNoHeroi)
          .valor;
      expect(danoResistido, 6);
    });

    test('desmaio da ativa faz troca automática sem custo de turno; todas desmaiadas dá derrota', () {
      const equipe = [
        Criatura(conteudo: inicialFogo, pv: 1),
        Criatura(conteudo: inicialGelo, pv: 1),
      ];
      const heroi = Heroi(equipe: equipe, ativa: 0);
      final monstro = criarMonstro(_conteudoMonstro(), 5);
      final estado = iniciarCombate(
        heroi: heroi,
        monstro: monstro,
        andar: 5,
        feiticosRestantes: 1,
      );

      final primeiro = turnoMonstro(estado, Rng(11));
      expect(primeiro.estado.resultado, ResultadoCombate.emAndamento);
      expect(primeiro.estado.heroi.equipe[0].desmaiada, isTrue);
      expect(primeiro.estado.heroi.ativa, 1);
      expect(
        primeiro.eventos.map((e) => e.tipo),
        containsAllInOrder([
          TipoEventoCombate.danoNoHeroi,
          TipoEventoCombate.desmaio,
          TipoEventoCombate.troca,
        ]),
      );

      final segundo = turnoMonstro(
        primeiro.estado.copyWith(
          intencao: const Intencao(tipo: TipoIntencao.ataque),
        ),
        Rng(11),
      );
      expect(segundo.estado.resultado, ResultadoCombate.derrota);
      expect(segundo.estado.heroi.todaEquipeDesmaiada, isTrue);
      expect(
        segundo.eventos.map((e) => e.tipo),
        containsAllInOrder([
          TipoEventoCombate.danoNoHeroi,
          TipoEventoCombate.desmaio,
          TipoEventoCombate.morteHeroi,
        ]),
      );
    });
  });

  group('domar', () {
    test('chanceDomar calcula base, ferido, atordoado e teto', () {
      final cheio = criarMonstro(_conteudoMonstro(), 1);
      expect(chanceDomar(cheio), closeTo(Regras.chanceDomarBase, 0.0001));

      final umPv = cheio.copyWith(pv: 1);
      final esperadoUmPv =
          Regras.chanceDomarBase +
          Regras.chanceDomarFerido * (1.0 - 1 / cheio.pvMax);
      expect(chanceDomar(umPv), closeTo(esperadoUmPv, 0.0001));

      final atordoado = umPv.copyWith(
        status: const [
          StatusAtivo(tipo: TipoStatus.atordoado, turnosRestantes: 1),
        ],
      );
      final esperadoAtordoado = (esperadoUmPv + Regras.bonusDomarAtordoado)
          .clamp(0.0, Regras.chanceDomarMax);
      expect(chanceDomar(atordoado), closeTo(esperadoAtordoado, 0.0001));
    });

    test('chanceDomar é 0 para chefe', () {
      final chefe = criarMonstro(_conteudoMonstro(), 8).copyWith(ehChefe: true);
      expect(chanceDomar(chefe), 0.0);
    });

    test('sem isca ou contra chefe não faz nada', () {
      final monstro = criarMonstro(_conteudoMonstro(), 1);
      final semIsca = iniciarCombate(
        heroi: const Heroi.inicial().copyWith(iscas: 0),
        monstro: monstro,
        andar: 1,
        feiticosRestantes: 1,
      );
      final resSemIsca = domar(semIsca, Rng(1));
      expect(resSemIsca.estado, semIsca);
      expect(resSemIsca.eventos, isEmpty);

      final comChefe = iniciarCombate(
        heroi: const Heroi.inicial(),
        monstro: criarMonstro(_conteudoMonstro(), 8).copyWith(ehChefe: true),
        andar: 8,
        feiticosRestantes: 1,
      );
      final resChefe = domar(comChefe, Rng(1));
      expect(resChefe.estado, comChefe);
      expect(resChefe.eventos, isEmpty);
    });

    test('sucesso com vaga adiciona na equipe e encerra com vitória', () {
      final monstro = criarMonstro(_conteudoMonstro(), 3).copyWith(pv: 1);
      final atordoado = monstro.copyWith(
        status: const [
          StatusAtivo(tipo: TipoStatus.atordoado, turnosRestantes: 1),
        ],
      );
      // Semente onde Rng.chance(0.95) é true
      var semente = 0;
      while (!Rng(semente).chance(chanceDomar(atordoado))) {
        semente++;
      }

      final estado = iniciarCombate(
        heroi: const Heroi.inicial(),
        monstro: atordoado,
        andar: 3,
        feiticosRestantes: 1,
      );
      final res = domar(estado, Rng(semente));

      expect(res.estado.resultado, ResultadoCombate.vitoria);
      expect(res.estado.heroi.iscas, Regras.iscasIniciais - 1);
      expect(res.estado.heroi.equipe.length, 2);
      final domada = res.estado.heroi.equipe.last;
      expect(domada.conteudo, atordoado.conteudo);
      expect(domada.nivel, Regras.nivelDomado(3));
      expect(domada.pv, Regras.pvCriatura(domada.nivel) ~/ 2);
      expect(res.estado.domadaPendente, isNull);
      expect(
        res.eventos.map((e) => e.tipo),
        contains(TipoEventoCombate.domado),
      );
    });

    test('sucesso com equipe cheia deixa em domadaPendente', () {
      final monstro = criarMonstro(_conteudoMonstro(), 1).copyWith(pv: 1);
      var semente = 0;
      while (!Rng(semente).chance(chanceDomar(monstro))) {
        semente++;
      }

      final equipeCheia = [
        criaturaInicialFogo,
        Criatura.inicial(inicialRaioTeste),
        Criatura.inicial(_conteudoMonstro(nome: 'Terceiro')),
      ];
      final estado = iniciarCombate(
        heroi: Heroi(equipe: equipeCheia),
        monstro: monstro,
        andar: 1,
        feiticosRestantes: 1,
      );
      final res = domar(estado, Rng(semente));

      expect(res.estado.resultado, ResultadoCombate.vitoria);
      expect(res.estado.heroi.equipe.length, 3);
      expect(res.estado.domadaPendente, isNotNull);
      expect(res.estado.domadaPendente!.conteudo, monstro.conteudo);
    });

    test('falha gasta isca e dispara turno do monstro', () {
      final monstro = criarMonstro(_conteudoMonstro(), 1);
      var semente = 0;
      while (Rng(semente).chance(chanceDomar(monstro))) {
        semente++;
      }

      final estado = iniciarCombate(
        heroi: const Heroi.inicial(),
        monstro: monstro,
        andar: 1,
        feiticosRestantes: 1,
      );
      final res = domar(estado, Rng(semente));

      expect(res.estado.resultado, ResultadoCombate.emAndamento);
      expect(res.estado.heroi.iscas, Regras.iscasIniciais - 1);
      expect(res.estado.heroi.equipe.length, 1);
      expect(res.estado.domadaPendente, isNull);
      expect(res.estado.turno, 2);
      expect(res.eventos.first.tipo, TipoEventoCombate.domarFalhou);
      expect(res.eventos.length, greaterThan(1));
    });

    test('chanceDomar soma bonus antes do clamp e mantém chefe em 0', () {
      final cheio = criarMonstro(_conteudoMonstro(), 1);
      expect(
        chanceDomar(cheio, bonus: 0.10),
        closeTo(Regras.chanceDomarBase + 0.10, 0.0001),
      );
      expect(
        chanceDomar(cheio, bonus: 2.0),
        closeTo(Regras.chanceDomarMax, 0.0001),
      );

      final chefe = criarMonstro(_conteudoMonstro(), 8).copyWith(ehChefe: true);
      expect(chanceDomar(chefe, bonus: 0.10), 0.0);

      // domar passa heroi.bonusDomar para chanceDomar.
      final chanceSemBonus = chanceDomar(cheio);
      final chanceComBonus = chanceDomar(cheio, bonus: 0.10);
      var semente = 0;
      while (Rng(semente).chance(chanceSemBonus) ||
          !Rng(semente).chance(chanceComBonus)) {
        semente++;
      }
      final semBonus = iniciarCombate(
        heroi: const Heroi.inicial(),
        monstro: cheio,
        andar: 1,
        feiticosRestantes: 1,
      );
      final comBonus = iniciarCombate(
        heroi: const Heroi.inicial().copyWith(bonusDomar: 0.10),
        monstro: cheio,
        andar: 1,
        feiticosRestantes: 1,
      );
      expect(
        domar(semBonus, Rng(semente)).estado.resultado,
        ResultadoCombate.emAndamento,
      );
      expect(
        domar(comBonus, Rng(semente)).estado.resultado,
        ResultadoCombate.vitoria,
      );
    });

    test('golpe forte aplica reducaoRecarga do herói com piso de 1 turno', () {
      final monstro = criarMonstro(
        _conteudoMonstro(),
        3,
      ).copyWith(pv: 200, pvMax: 200);
      final heroiBase = Heroi(equipe: [criaturaInicialFogo.copyWith(nivel: 3)]);
      final golpeForteIdx = heroiBase.criaturaAtiva.golpes.indexWhere(
        (g) => g.ehForte,
      );
      expect(golpeForteIdx, greaterThanOrEqualTo(0));
      final recargaBase = heroiBase.criaturaAtiva.golpes[golpeForteIdx].recarga;

      final estadoNormal = iniciarCombate(
        heroi: heroiBase,
        monstro: monstro,
        andar: 3,
        feiticosRestantes: 1,
      );
      final resNormal = golpear(estadoNormal, golpeForteIdx, Rng(1));
      expect(resNormal.estado.heroi.criaturaAtiva.recargaForte, recargaBase);

      final estadoReduzido = iniciarCombate(
        heroi: heroiBase.copyWith(reducaoRecarga: 1),
        monstro: monstro,
        andar: 3,
        feiticosRestantes: 1,
      );
      final resReduzido = golpear(estadoReduzido, golpeForteIdx, Rng(1));
      expect(
        resReduzido.estado.heroi.criaturaAtiva.recargaForte,
        recargaBase - 1,
      );

      final estadoPiso = iniciarCombate(
        heroi: heroiBase.copyWith(reducaoRecarga: 99),
        monstro: monstro,
        andar: 3,
        feiticosRestantes: 1,
      );
      final resPiso = golpear(estadoPiso, golpeForteIdx, Rng(1));
      expect(resPiso.estado.heroi.criaturaAtiva.recargaForte, 1);
    });
  });
}

const ConteudoMonstro inicialRaioTeste = ConteudoMonstro(
  nome: 'Centelhinha',
  descricao: 'Criatura elétrica de teste.',
  personalidade: 'Ágil',
  aparencia: AparenciaMonstro(
    corpo: CorpoMonstro.b,
    cor: CorMonstro.amarelo,
    olhos: OlhosMonstro.yellow,
    boca: BocaMonstro.a,
    bracos: BracosMonstro.a,
    pernas: PernasMonstro.a,
  ),
  elemento: Elemento.raio,
  fraqueza: Elemento.terra,
  falaEntrada: 'Faíscas no ar!',
  falaDerrota: 'Descarga encerrada.',
);
