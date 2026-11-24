import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/monstro.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/game/tracos.dart';

ConteudoMonstro _conteudo({
  String nome = 'Fantasma do Wi-Fi',
  Elemento elemento = Elemento.terra,
}) {
  return ConteudoMonstro(
    nome: nome,
    descricao: 'Um espectro de sinal fraco.',
    personalidade: 'teimoso',
    aparencia: const AparenciaMonstro(
      corpo: CorpoMonstro.a,
      cor: CorMonstro.verde,
      olhos: OlhosMonstro.angryRed,
      boca: BocaMonstro.a,
      bracos: BracosMonstro.a,
      pernas: PernasMonstro.a,
      chifres: ChifresMonstro.hornSmall,
    ),
    elemento: elemento,
    fraqueza: Elemento.gelo,
    falaEntrada: 'Sem conexão.',
    falaDerrota: 'Desconectado.',
  );
}

EstadoCombate _estadoBase({
  required Monstro monstro,
  Heroi? heroi,
  Intencao intencao = const Intencao(tipo: TipoIntencao.ataque),
}) {
  return EstadoCombate(
    heroi: heroi ?? const Heroi.inicial(),
    monstro: monstro,
    andar: 4,
    feiticosRestantes: 1,
    intencao: intencao,
  );
}

void main() {
  group('Traços de monstro', () {
    test(
      'sem traço mantém dano e comportamento padrão e JSON ausente vira null',
      () {
        final monstro = criarMonstro(
          _conteudo(),
          4,
        ).copyWith(pv: 100, pvMax: 100);
        expect(monstro.traco, isNull);

        final jsonSemTraco = Map<String, dynamic>.from(monstro.toJson())
          ..remove('traco');
        expect(Monstro.fromJson(jsonSemTraco).traco, isNull);

        final estado = _estadoBase(
          monstro: monstro,
          intencao: const Intencao(tipo: TipoIntencao.defender),
        );
        final res = golpear(estado, 0, Rng(7));
        expect(
          res.eventos.any((e) => e.tipo == TipoEventoCombate.danoNoHeroi),
          isFalse,
        );
        expect(
          res.eventos.any((e) => e.tipo == TipoEventoCombate.cura),
          isFalse,
        );
      },
    );

    test(
      'Blindado reduz pela metade golpes neutros, mas não golpes elementais',
      () {
        final normal = criarMonstro(
          _conteudo(elemento: Elemento.fogo),
          4,
        ).copyWith(pv: 100, pvMax: 100, def: 0);
        final blindado = normal.copyWith(traco: Traco.blindado);

        final resNormalNeutro = golpear(
          _estadoBase(
            monstro: normal,
            intencao: const Intencao(tipo: TipoIntencao.defender),
          ),
          0,
          Rng(11),
        );
        final resBlindadoNeutro = golpear(
          _estadoBase(
            monstro: blindado,
            intencao: const Intencao(tipo: TipoIntencao.defender),
          ),
          0,
          Rng(11),
        );

        final danoNormal = resNormalNeutro.eventos
            .firstWhere((e) => e.tipo == TipoEventoCombate.danoNoMonstro)
            .valor!;
        final eventoBlindado = resBlindadoNeutro.eventos.firstWhere(
          (e) => e.tipo == TipoEventoCombate.danoNoMonstro,
        );
        expect(
          eventoBlindado.valor,
          (danoNormal * Regras.fatorBlindado).round(),
        );
        expect(eventoBlindado.descricao, contains('blindada'));

        // Golpe elemental (índice 1) não sofre redução de Blindado.
        final resNormalElem = golpear(
          _estadoBase(
            monstro: normal,
            intencao: const Intencao(tipo: TipoIntencao.defender),
          ),
          1,
          Rng(11),
        );
        final resBlindadoElem = golpear(
          _estadoBase(
            monstro: blindado,
            intencao: const Intencao(tipo: TipoIntencao.defender),
          ),
          1,
          Rng(11),
        );
        final danoNormalElem = resNormalElem.eventos
            .firstWhere((e) => e.tipo == TipoEventoCombate.danoNoMonstro)
            .valor!;
        final danoBlindadoElem = resBlindadoElem.eventos
            .firstWhere((e) => e.tipo == TipoEventoCombate.danoNoMonstro)
            .valor!;
        expect(danoBlindadoElem, danoNormalElem);
      },
    );

    test(
      'Espinhoso devolve parte do dano recebido (mínimo 1) à criatura ativa',
      () {
        final espinhoso = criarMonstro(
          _conteudo(),
          4,
        ).copyWith(pv: 100, pvMax: 100, def: 0, traco: Traco.espinhoso);
        final estado = _estadoBase(
          monstro: espinhoso,
          intencao: const Intencao(tipo: TipoIntencao.defender),
        );
        final pvAntes = estado.heroi.pv;

        final res = golpear(estado, 1, Rng(5));
        final danoNoMonstro = res.eventos
            .firstWhere((e) => e.tipo == TipoEventoCombate.danoNoMonstro)
            .valor!;
        final eventoEspinhos = res.eventos.firstWhere(
          (e) => e.tipo == TipoEventoCombate.danoNoHeroi,
        );
        final esperado = (danoNoMonstro * Regras.fracaoEspinhoso).round();
        expect(eventoEspinhos.valor, esperado >= 1 ? esperado : 1);
        expect(eventoEspinhos.descricao, contains('espinhos'));
        expect(res.estado.heroi.pv, pvAntes - eventoEspinhos.valor!);
      },
    );

    test(
      'Regenera cura parte do PV máximo no fim do turno do monstro se vivo',
      () {
        final regenera = criarMonstro(
          _conteudo(),
          4,
        ).copyWith(pv: 30, pvMax: 50, traco: Traco.regenera);
        final estado = _estadoBase(
          monstro: regenera,
          intencao: const Intencao(tipo: TipoIntencao.defender),
        );

        final res = turnoMonstro(estado, Rng(9));
        final esperado = (50 * Regras.fracaoRegenera).round();
        expect(res.estado.monstro.pv, 30 + esperado);
        final eventoCura = res.eventos.firstWhere(
          (e) => e.tipo == TipoEventoCombate.cura,
        );
        expect(eventoCura.valor, esperado);
        expect(eventoCura.descricao, contains('se remendou'));
      },
    );

    test('Furioso multiplica o ataque quando está abaixo da metade do PV', () {
      final acimaMetade = criarMonstro(
        _conteudo(),
        5,
      ).copyWith(pv: 30, pvMax: 50, atq: 10, traco: Traco.furioso);
      final abaixoMetade = acimaMetade.copyWith(pv: 20);

      final resNormal = turnoMonstro(
        _estadoBase(monstro: acimaMetade),
        Rng(13),
      );
      final resFurioso = turnoMonstro(
        _estadoBase(monstro: abaixoMetade),
        Rng(13),
      );

      final danoNormal = resNormal.eventos
          .firstWhere((e) => e.tipo == TipoEventoCombate.danoNoHeroi)
          .valor!;
      final eventoFurioso = resFurioso.eventos.firstWhere(
        (e) => e.tipo == TipoEventoCombate.danoNoHeroi,
      );
      expect(eventoFurioso.valor!, greaterThan(danoNormal));
      expect(eventoFurioso.descricao, contains('fúria'));

      final previstoNormal = calcularValorPrevisto(
        TipoIntencao.ataque,
        acimaMetade,
        const Heroi.inicial(),
      );
      final previstoFurioso = calcularValorPrevisto(
        TipoIntencao.ataque,
        abaixoMetade,
        const Heroi.inicial(),
      );
      expect(previstoFurioso, greaterThan(previstoNormal));
    });

    test(
      'Oportunista multiplica o dano quando o jogador troca de criatura',
      () {
        const heroi = Heroi(
          equipe: [
            criaturaInicialFogo,
            Criatura(conteudo: inicialGelo, pv: Regras.pvInicial),
          ],
        );
        final semTraco = criarMonstro(
          _conteudo(),
          5,
        ).copyWith(pv: 50, pvMax: 50, atq: 10);
        final oportunista = semTraco.copyWith(traco: Traco.oportunista);

        final resSemTraco = trocar(
          _estadoBase(monstro: semTraco, heroi: heroi),
          1,
          Rng(17),
        );
        final resOportunista = trocar(
          _estadoBase(monstro: oportunista, heroi: heroi),
          1,
          Rng(17),
        );

        final danoBase = resSemTraco.eventos
            .firstWhere((e) => e.tipo == TipoEventoCombate.danoNoHeroi)
            .valor!;
        final eventoOportunista = resOportunista.eventos.firstWhere(
          (e) => e.tipo == TipoEventoCombate.danoNoHeroi,
        );
        expect(
          eventoOportunista.valor,
          (danoBase * Regras.multOportunista).round(),
        );
        expect(eventoOportunista.descricao, contains('troca'));
      },
    );

    test('JSON round-trip de traco e textos de UI para todos os traços', () {
      for (final traco in Traco.values) {
        final monstro = criarMonstro(_conteudo(), 2).copyWith(traco: traco);
        final reconstruido = Monstro.fromJson(monstro.toJson());
        expect(reconstruido.traco, traco);
        expect(nomeTraco(traco), isNotEmpty);
        expect(descricaoTraco(traco), isNotEmpty);
      }
    });

    test('sortearTraco respeita chance por andar e limite 0.6; elite sempre tem traço', () {
      expect(Regras.chanceTraco(1), closeTo(0.10, 1e-9));
      expect(Regras.chanceTraco(4), closeTo(0.40, 1e-9));
      expect(Regras.chanceTraco(6), closeTo(0.60, 1e-9));
      expect(Regras.chanceTraco(7), closeTo(0.60, 1e-9));

      var comTracoAndar1 = 0;
      var comTracoAndar7 = 0;
      final rng1 = Rng(100);
      final rng7 = Rng(200);
      const amostras = 500;
      for (var i = 0; i < amostras; i++) {
        if (sortearTraco(1, rng1) != null) comTracoAndar1++;
        if (sortearTraco(7, rng7) != null) comTracoAndar7++;
      }
      expect(comTracoAndar1, greaterThan(20));
      expect(comTracoAndar1, lessThan(90));
      expect(comTracoAndar7, greaterThan(250));
      expect(comTracoAndar7, lessThan(350));

      final rngElite = Rng(300);
      for (var i = 0; i < 30; i++) {
        final elite = criarMonstro(_conteudo(), 5, elite: true, rng: rngElite);
        expect(elite.elite, isTrue);
        expect(elite.traco, isNotNull);
        expect(elite.pvMax, (Regras.pvMonstro(5) * Regras.multPvElite).round());
        expect(elite.atq, Regras.atqMonstro(5) + Regras.bonusAtqElite);
      }

      final eliteJson = criarMonstro(
        _conteudo(),
        4,
        traco: Traco.furioso,
        elite: true,
      ).toJson();
      final eliteReconstruido = Monstro.fromJson(eliteJson);
      expect(eliteReconstruido.elite, isTrue);
      expect(eliteReconstruido.traco, Traco.furioso);

      eliteJson.remove('elite');
      expect(Monstro.fromJson(eliteJson).elite, isFalse);

      final chefe = criarChefe(
        ConteudoChefe(monstro: _conteudo(), falasFases: const []),
      );
      expect(chefe.traco, isNull);
      expect(chefe.elite, isFalse);
    });

    test('domar elite tem penalidade de chance e criatura domada entra com nível +1', () {
      final comum = criarMonstro(_conteudo(), 4).copyWith(pv: 10, pvMax: 40);
      final elite = comum.copyWith(elite: true);
      expect(
        chanceDomar(elite),
        closeTo(chanceDomar(comum) - Regras.penalidadeDomarElite, 1e-9),
      );

      final estado = _estadoBase(
        monstro: elite.copyWith(pv: 1),
        heroi: const Heroi.inicial().copyWith(iscas: 3),
      );
      // Encontra semente que garanta sucesso na captura.
      ResultadoAcao? sucesso;
      for (var s = 1; s < 50; s++) {
        final res = domar(estado, Rng(s));
        if (res.estado.resultado == ResultadoCombate.vitoria) {
          sucesso = res;
          break;
        }
      }
      expect(sucesso, isNotNull);
      expect(
        sucesso!.estado.heroi.equipe.last.nivel,
        Regras.nivelDomado(4) + 1,
      );
    });
  });
}
