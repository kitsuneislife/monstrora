import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/feitico.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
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
    cor: CorMonstro.vermelho,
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
    'NÃO VOU CAIR!',
  ],
);

Veredito _veredito({
  EfeitoFeitico efeito = EfeitoFeitico.dano,
  Elemento elemento = Elemento.fogo,
  Potencia potencia = Potencia.media,
  int criatividade = 3,
  String narracao = 'Uma faísca cruza a sala.',
}) {
  return Veredito(
    interpretacao: 'Ação mágica de teste',
    efeito: efeito,
    elemento: elemento,
    potencia: potencia,
    criatividade: criatividade,
    narracao: narracao,
  );
}

EstadoCombate _estadoPadrao({
  int andar = 4,
  int pvHeroi = 30,
  int pvBaseHeroi = 30,
  int pvMonstro = 40,
  int atqMonstro = 6,
  bool ehChefe = false,
  int feiticosRestantes = 1,
}) {
  final monstro = ehChefe
      ? criarChefe(_chefePadrao, andar).copyWith(pv: pvMonstro, pvMax: 60)
      : criarMonstro(
          _monstroPadrao,
          andar,
        ).copyWith(pv: pvMonstro, pvMax: pvMonstro, atq: atqMonstro);
  return iniciarCombate(
    heroi: Heroi(bonusPv: pvBaseHeroi - Regras.pvInicial).copyWith(pv: pvHeroi),
    monstro: monstro,
    andar: andar,
    feiticosRestantes: feiticosRestantes,
  );
}

void main() {
  group('fórmula determinística e tetos', () {
    test('tabela completa de valores por andar x potência x crítico', () {
      const esperado = <int, Map<(Potencia, bool), int>>{
        1: {
          (Potencia.fraca, false): 5,
          (Potencia.fraca, true): 7,
          (Potencia.media, false): 8,
          (Potencia.media, true): 12,
          (Potencia.forte, false): 12,
          (Potencia.forte, true): 18,
        },
        2: {
          (Potencia.fraca, false): 6,
          (Potencia.fraca, true): 9,
          (Potencia.media, false): 10,
          (Potencia.media, true): 15,
          (Potencia.forte, false): 15,
          (Potencia.forte, true): 23,
        },
        3: {
          (Potencia.fraca, false): 7,
          (Potencia.fraca, true): 11,
          (Potencia.media, false): 12,
          (Potencia.media, true): 18,
          (Potencia.forte, false): 18,
          (Potencia.forte, true): 27,
        },
        4: {
          (Potencia.fraca, false): 8,
          (Potencia.fraca, true): 13,
          (Potencia.media, false): 14,
          (Potencia.media, true): 21,
          (Potencia.forte, false): 21,
          (Potencia.forte, true): 32,
        },
        5: {
          (Potencia.fraca, false): 10,
          (Potencia.fraca, true): 14,
          (Potencia.media, false): 16,
          (Potencia.media, true): 24,
          (Potencia.forte, false): 24,
          (Potencia.forte, true): 36,
        },
        6: {
          (Potencia.fraca, false): 11,
          (Potencia.fraca, true): 16,
          (Potencia.media, false): 18,
          (Potencia.media, true): 27,
          (Potencia.forte, false): 27,
          (Potencia.forte, true): 41,
        },
        7: {
          (Potencia.fraca, false): 12,
          (Potencia.fraca, true): 18,
          (Potencia.media, false): 20,
          (Potencia.media, true): 30,
          (Potencia.forte, false): 30,
          (Potencia.forte, true): 45,
        },
        8: {
          (Potencia.fraca, false): 13,
          (Potencia.fraca, true): 20,
          (Potencia.media, false): 22,
          (Potencia.media, true): 33,
          (Potencia.forte, false): 33,
          (Potencia.forte, true): 50,
        },
      };

      for (var andar = 1; andar <= Regras.totalAndares; andar++) {
        for (final potencia in Potencia.values) {
          for (final critico in const [false, true]) {
            expect(
              calcularValorFeitico(
                andar: andar,
                potencia: potencia,
                critico: critico,
              ),
              esperado[andar]![(potencia, critico)],
              reason: 'andar=$andar potencia=$potencia critico=$critico',
            );
          }
        }
      }
    });

    test('teto no andar 8 é 50 e andares fora da faixa sofrem clamp', () {
      expect(tetoFeitico(8), 50);
      expect(tetoFeitico(99), 50);
      expect(
        calcularValorFeitico(
          andar: 0,
          potencia: Potencia.media,
          critico: false,
        ),
        calcularValorFeitico(
          andar: 1,
          potencia: Potencia.media,
          critico: false,
        ),
      );
    });

    test('ouro por criatividade: 0 para ≤ 3, 8 para 4, 10 para 5 e clamp defensivo', () {
      expect(calcularOuroCriatividade(-5), 0);
      expect(calcularOuroCriatividade(1), 0);
      expect(calcularOuroCriatividade(2), 0);
      expect(calcularOuroCriatividade(3), 0);
      expect(calcularOuroCriatividade(4), 8);
      expect(calcularOuroCriatividade(5), 10);
      expect(calcularOuroCriatividade(1000), 10);
    });
  });

  group('crítico e efeitos em combate', () {
    test(
      'crítico é decidido no código por elemento == fraqueza do monstro',
      () {
        final estado = _estadoPadrao(andar: 4, pvMonstro: 100);
        final semCritico = aplicarFeitico(
          estado,
          _veredito(elemento: Elemento.fogo, potencia: Potencia.media),
          4,
          rng: Rng(1),
        );
        expect(semCritico.critico, isFalse);
        expect(semCritico.valor, 14);

        final comCritico = aplicarFeitico(
          estado,
          _veredito(elemento: Elemento.gelo, potencia: Potencia.media),
          4,
          rng: Rng(1),
        );
        expect(comCritico.critico, isTrue);
        expect(comCritico.valor, 21);
        expect(
          comCritico.eventos.any((e) => e.tipo == TipoEventoCombate.critico),
          isTrue,
        );

        final monstroFraquezaNenhum = estado.copyWith(
          monstro: estado.monstro.copyWith(
            conteudo: _monstroPadrao.copyWith(fraqueza: Elemento.nenhum),
          ),
        );
        final elementoNenhum = aplicarFeitico(
          monstroFraquezaNenhum,
          _veredito(elemento: Elemento.nenhum, potencia: Potencia.media),
          4,
          rng: Rng(1),
        );
        expect(elementoNenhum.critico, isFalse);
      },
    );

    test('dano mata o monstro sem acionar turnoMonstro e dispara troca de fase em chefe', () {
      final estadoMortal = _estadoPadrao(andar: 4, pvMonstro: 10);
      final vitoria = aplicarFeitico(
        estadoMortal,
        _veredito(efeito: EfeitoFeitico.dano, potencia: Potencia.media),
        4,
        rng: Rng(1),
      );
      expect(vitoria.estado.resultado, ResultadoCombate.vitoria);
      expect(vitoria.estado.monstro.pv, 0);
      expect(vitoria.estado.feiticosRestantes, 0);
      expect(
        vitoria.eventos.any((e) => e.tipo == TipoEventoCombate.morteMonstro),
        isTrue,
      );
      expect(
        vitoria.eventos.any((e) => e.tipo == TipoEventoCombate.danoNoHeroi),
        isFalse,
      );

      final estadoChefe = _estadoPadrao(andar: 8, ehChefe: true, pvMonstro: 40);
      final faseChefe = aplicarFeitico(
        estadoChefe,
        _veredito(
          efeito: EfeitoFeitico.dano,
          elemento: Elemento.gelo,
          potencia: Potencia.forte,
        ),
        8,
        rng: Rng(1),
      );
      expect(faseChefe.valor, 50);
      expect(faseChefe.estado.resultado, ResultadoCombate.vitoria);
      expect(faseChefe.estado.monstro.pv, 0);

      final estadoChefeVivo = _estadoPadrao(
        andar: 8,
        ehChefe: true,
        pvMonstro: 59,
      );
      final trocaFase = aplicarFeitico(
        estadoChefeVivo,
        _veredito(
          efeito: EfeitoFeitico.dano,
          elemento: Elemento.gelo,
          potencia: Potencia.forte,
        ),
        8,
        rng: Rng(1),
      );
      expect(trocaFase.estado.monstro.fase, Regras.fase3);
      expect(
        trocaFase.eventos.any((e) => e.tipo == TipoEventoCombate.trocaFase),
        isTrue,
      );
    });

    test(
      'queimar aplica status sem dano imediato e faz tick no turnoMonstro',
      () {
        // Andar 4, média = 14 → ceil(14/3) = 5 por turno, 3 turnos (1 tick no turnoMonstro → 2 restantes).
        final estado = _estadoPadrao(andar: 4, pvMonstro: 40);
        final resultado = aplicarFeitico(
          estado,
          _veredito(
            efeito: EfeitoFeitico.queimar,
            elemento: Elemento.fogo,
            potencia: Potencia.media,
          ),
          4,
          rng: Rng(1),
        );

        expect(resultado.valor, 14);
        expect(resultado.statusAplicado?.tipo, TipoStatus.queimando);
        expect(resultado.statusAplicado?.valor, 5);
        expect(resultado.statusAplicado?.turnosRestantes, 3);
        expect(
          resultado.eventos.any(
            (e) => e.tipo == TipoEventoCombate.danoNoMonstro,
          ),
          isFalse,
        );
        expect(
          resultado.eventos.any(
            (e) =>
                e.tipo == TipoEventoCombate.statusTick &&
                e.status == TipoStatus.queimando &&
                e.valor == 5,
          ),
          isTrue,
        );
        expect(resultado.estado.monstro.pv, 40 - 5);
        final statusFinal = resultado.estado.monstro.status.singleWhere(
          (s) => s.tipo == TipoStatus.queimando,
        );
        expect(statusFinal.turnosRestantes, 2);
      },
    );

    test('congelar causa dano e atordoa por 1 turno impedindo o ataque', () {
      final estado = _estadoPadrao(andar: 4, pvHeroi: 30, pvMonstro: 40);
      final resultado = aplicarFeitico(
        estado,
        _veredito(
          efeito: EfeitoFeitico.congelar,
          elemento: Elemento.gelo,
          potencia: Potencia.media,
        ),
        4,
        rng: Rng(1),
      );

      expect(resultado.critico, isTrue);
      expect(resultado.valor, 21);
      expect(resultado.estado.monstro.pv, 40 - 21);
      expect(
        resultado.eventos.any(
          (e) => e.tipo == TipoEventoCombate.atordoadoPulou,
        ),
        isTrue,
      );
      expect(
        resultado.eventos.any((e) => e.tipo == TipoEventoCombate.danoNoHeroi),
        isFalse,
      );
      expect(resultado.estado.heroi.pv, 30);
    });

    test(
      'cura soma valor sem ultrapassar pvMax antes da resposta do monstro',
      () {
        final estado = _estadoPadrao(andar: 4, pvHeroi: 25, pvBaseHeroi: 30);
        final resultado = aplicarFeitico(
          estado,
          _veredito(
            efeito: EfeitoFeitico.cura,
            elemento: Elemento.luz,
            potencia: Potencia.media,
          ),
          4,
          rng: Rng(1),
        );

        final eventoCura = resultado.eventos.firstWhere(
          (e) => e.tipo == TipoEventoCombate.cura,
        );
        expect(eventoCura.valor, 5);
        expect(resultado.estado.heroi.pv, lessThanOrEqualTo(30));
      },
    );

    test('escudo protege o herói no turnoMonstro e reduz dano recebido', () {
      final estado = _estadoPadrao(
        andar: 4,
        pvHeroi: 30,
        pvBaseHeroi: 30,
        atqMonstro: 10,
      );
      final resultado = aplicarFeitico(
        estado,
        _veredito(
          efeito: EfeitoFeitico.escudo,
          elemento: Elemento.terra,
          potencia: Potencia.forte,
        ),
        4,
        rng: Rng(1),
      );

      expect(resultado.valor, 21);
      expect(resultado.statusNoMonstro, isFalse);
      expect(resultado.statusAplicado?.tipo, TipoStatus.escudo);
      expect(resultado.estado.heroi.pv, 30);
      expect(resultado.estado.heroi.escudoAtual, greaterThan(0));
    });

    test('atordoar forte dura 2 turnos (sobra 1 após o monstro pular)', () {
      final estado = _estadoPadrao(andar: 4, pvMonstro: 40);
      final resultado = aplicarFeitico(
        estado,
        _veredito(
          efeito: EfeitoFeitico.atordoar,
          elemento: Elemento.raio,
          potencia: Potencia.forte,
        ),
        4,
        rng: Rng(1),
      );

      expect(resultado.statusAplicado?.turnosRestantes, 2);
      expect(
        resultado.eventos.any(
          (e) => e.tipo == TipoEventoCombate.atordoadoPulou,
        ),
        isTrue,
      );
      final restante = resultado.estado.monstro.status.singleWhere(
        (s) => s.tipo == TipoStatus.atordoado,
      );
      expect(restante.turnosRestantes, 1);
    });

    test('enfraquecer reduz ataque do monstro durante 2 turnos', () {
      final estado = _estadoPadrao(andar: 4, pvHeroi: 30, atqMonstro: 10);
      final resultado = aplicarFeitico(
        estado,
        _veredito(
          efeito: EfeitoFeitico.enfraquecer,
          elemento: Elemento.sombra,
          potencia: Potencia.media,
        ),
        4,
        rng: Rng(1),
      );

      expect(resultado.statusAplicado?.tipo, TipoStatus.enfraquecido);
      final restante = resultado.estado.monstro.status.singleWhere(
        (s) => s.tipo == TipoStatus.enfraquecido,
      );
      expect(restante.turnosRestantes, 1);
      // Sem enfraquecido seria ~10 + d6 - 3 - 1 >= 7; com × 0,6 vira 6 + d6 - 3 - 1.
      final eventoDano = resultado.eventos.firstWhere(
        (e) => e.tipo == TipoEventoCombate.danoNoHeroi,
      );
      expect(eventoDano.valor, lessThanOrEqualTo(8));
    });

    test('fugir encerra combate sem turnoMonstro; contra chefe vira nada com fugaBloqueada', () {
      final normal = _estadoPadrao(andar: 3, ehChefe: false);
      final fugaOk = aplicarFeitico(
        normal,
        _veredito(
          efeito: EfeitoFeitico.fugir,
          elemento: Elemento.nenhum,
          potencia: Potencia.media,
          criatividade: 4,
          narracao: 'Você some na fumaça.',
        ),
        3,
        rng: Rng(1),
      );
      expect(fugaOk.fugaBloqueada, isFalse);
      expect(fugaOk.efeitoAplicado, EfeitoFeitico.fugir);
      expect(fugaOk.valor, 0);
      expect(fugaOk.critico, isFalse);
      expect(fugaOk.ouroBonus, 8);
      expect(fugaOk.estado.resultado, ResultadoCombate.fuga);
      expect(fugaOk.narracaoExibicao, 'Você some na fumaça.');
      expect(
        fugaOk.eventos.any((e) => e.tipo == TipoEventoCombate.danoNoHeroi),
        isFalse,
      );

      final chefe = _estadoPadrao(andar: 8, ehChefe: true, pvMonstro: 60);
      final fugaChefe = aplicarFeitico(
        chefe,
        _veredito(
          efeito: EfeitoFeitico.fugir,
          elemento: Elemento.gelo,
          potencia: Potencia.forte,
          criatividade: 4,
          narracao: 'Você corre para a porta.',
        ),
        8,
        rng: Rng(1),
      );
      expect(fugaChefe.fugaBloqueada, isTrue);
      expect(fugaChefe.efeitoAplicado, EfeitoFeitico.nada);
      expect(fugaChefe.valor, 0);
      expect(fugaChefe.critico, isFalse);
      expect(fugaChefe.narracaoExibicao, narracaoFugaBloqueada);
      expect(fugaChefe.estado.resultado, ResultadoCombate.emAndamento);
      expect(
        fugaChefe.eventos.any((e) => e.tipo == TipoEventoCombate.danoNoHeroi),
        isTrue,
      );
    });

    test(
      'nada aciona turnoMonstro e combate sem cargas ou encerrado é no-op',
      () {
        final estado = _estadoPadrao(andar: 2);
        final nada = aplicarFeitico(
          estado,
          _veredito(
            efeito: EfeitoFeitico.nada,
            elemento: Elemento.gelo,
            potencia: Potencia.forte,
            criatividade: 1,
          ),
          2,
          rng: Rng(1),
        );
        expect(nada.efeitoAplicado, EfeitoFeitico.nada);
        expect(nada.valor, 0);
        expect(nada.critico, isFalse);
        expect(nada.estado.feiticosRestantes, 0);
        expect(
          nada.eventos.any((e) => e.tipo == TipoEventoCombate.danoNoHeroi),
          isTrue,
        );

        final semCargas = aplicarFeitico(
          nada.estado,
          _veredito(efeito: EfeitoFeitico.dano),
          2,
          rng: Rng(1),
        );
        expect(semCargas.estado, nada.estado);
        expect(semCargas.eventos, isEmpty);
        expect(semCargas.valor, 0);
      },
    );
  });
}
