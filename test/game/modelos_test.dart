import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/modelos/monstro.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/modelos/partida.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/modelos/status.dart';
import 'package:masmorra_viva/game/regras.dart';

Map<String, dynamic> _redecodificar(Map<String, dynamic> json) {
  return jsonDecode(jsonEncode(json)) as Map<String, dynamic>;
}

void main() {
  const aparencia = AparenciaMonstro(
    corpo: CorpoMonstro.c,
    cor: CorMonstro.roxo,
    olhos: OlhosMonstro.psychoDark,
    boca: BocaMonstro.closedFangs,
    bracos: BracosMonstro.b,
    pernas: PernasMonstro.d,
    chifres: ChifresMonstro.hornLarge,
  );

  const monstroConteudo = ConteudoMonstro(
    nome: 'Braseiro Sombrio',
    descricao: 'Criatura feita de cinzas e brasas antigas.',
    personalidade: 'arrogante',
    aparencia: aparencia,
    elemento: Elemento.fogo,
    fraqueza: Elemento.gelo,
    falaEntrada: 'Suas vestes vão virar fumaça.',
    falaDerrota: 'As brasas ainda guardam calor.',
  );

  const eventoConteudo = ConteudoEvento(
    titulo: 'Altar da Balança',
    texto: 'Uma balança de cobre pede uma oferenda silenciosa.',
    opcoes: [
      OpcaoEvento(
        rotulo: 'Deixar uma moeda',
        resultado: 'A balança devolve brilho em dobro.',
        efeito: EfeitoEvento.ganhaOuro,
        intensidade: Intensidade.media,
      ),
      OpcaoEvento(
        rotulo: 'Tocar a lâmina',
        resultado: 'Um corte raso desperta um antigo vigor.',
        efeito: EfeitoEvento.perdeVida,
        intensidade: Intensidade.leve,
      ),
    ],
  );

  const chefeConteudo = ConteudoChefe(
    monstro: monstroConteudo,
    falasFases: [
      'Entrem na fornalha do último andar.',
      'Minhas chamas ainda não chegaram ao auge.',
      'Tudo queimará comigo antes do fim.',
    ],
  );

  const arma = Item(
    id: 'arma-1',
    slot: Slot.arma,
    raridade: Raridade.epico,
    bonus: 5,
    efeitoEspecial: EfeitoItem.queimar,
    nome: 'Lâmina da Brasa',
    descricao: 'Espada forjada em carvão eterno.',
    icone: 'espada',
  );

  const armadura = Item(
    id: 'armadura-1',
    slot: Slot.armadura,
    raridade: Raridade.raro,
    bonus: 3,
    efeitoEspecial: EfeitoItem.nenhum,
    nome: 'Cota de Escamas',
    descricao: 'Placas leves que amortecem golpes.',
    icone: 'escudo',
  );

  const amuleto = Item(
    id: 'amuleto-1',
    slot: Slot.amuleto,
    raridade: Raridade.lendario,
    bonus: 7,
    efeitoEspecial: EfeitoItem.segundaChance,
    nome: 'Coração de Obsidiana',
    descricao: 'Recusa a primeira queda do portador.',
    icone: 'amuleto',
  );

  const itemMochila = Item(
    id: 'mochila-1',
    slot: Slot.arma,
    raridade: Raridade.incomum,
    bonus: 2,
    efeitoEspecial: EfeitoItem.rouboVida,
    nome: 'Adaga Sanguessuga',
    descricao: 'Guarda fio frio dentro da bainha.',
    icone: 'adaga',
  );

  group('Serialização JSON e igualdade', () {
    test('StatusAtivo cobre todos os TipoStatus e faz ida e volta JSON', () {
      for (final tipo in TipoStatus.values) {
        final original = StatusAtivo(tipo: tipo, valor: 4, turnosRestantes: 3);
        final restaurado = StatusAtivo.fromJson(
          _redecodificar(original.toJson()),
        );
        expect(restaurado, original);
        expect(restaurado.hashCode, original.hashCode);
      }
    });

    test('ItemSorteado e Item cobrem enums e fazem ida e volta JSON', () {
      for (final slot in Slot.values) {
        for (final raridade in Raridade.values) {
          for (final efeito in EfeitoItem.values) {
            final sorteado = ItemSorteado(
              slot: slot,
              raridade: raridade,
              bonus: 4,
              efeitoEspecial: efeito,
            );
            final restauradoSorteado = ItemSorteado.fromJson(
              _redecodificar(sorteado.toJson()),
            );
            expect(restauradoSorteado, sorteado);
            expect(restauradoSorteado.hashCode, sorteado.hashCode);
          }
        }
      }

      final itemRestaurado = Item.fromJson(_redecodificar(arma.toJson()));
      expect(itemRestaurado, arma);
      expect(itemRestaurado.hashCode, arma.hashCode);
    });

    test('modelos de conteúdo e seus enums fazem ida e volta JSON', () {
      final aparenciaRestaurada = AparenciaMonstro.fromJson(
        _redecodificar(aparencia.toJson()),
      );
      expect(aparenciaRestaurada, aparencia);
      expect(aparenciaRestaurada.hashCode, aparencia.hashCode);

      for (final elemento in Elemento.values) {
        final conteudo = monstroConteudo.copyWith(
          elemento: elemento,
          fraqueza:
              Elemento.values[(elemento.index + 1) % Elemento.values.length],
        );
        final restaurado = ConteudoMonstro.fromJson(
          _redecodificar(conteudo.toJson()),
        );
        expect(restaurado, conteudo);
        expect(restaurado.hashCode, conteudo.hashCode);
      }

      for (final efeito in EfeitoEvento.values) {
        for (final intensidade in Intensidade.values) {
          final opcao = OpcaoEvento(
            rotulo: 'Testar',
            resultado: 'Resultado',
            efeito: efeito,
            intensidade: intensidade,
          );
          final restaurada = OpcaoEvento.fromJson(
            _redecodificar(opcao.toJson()),
          );
          expect(restaurada, opcao);
          expect(restaurada.hashCode, opcao.hashCode);
        }
      }

      final eventoRestaurado = ConteudoEvento.fromJson(
        _redecodificar(eventoConteudo.toJson()),
      );
      expect(eventoRestaurado, eventoConteudo);
      expect(eventoRestaurado.hashCode, eventoConteudo.hashCode);

      final chefeRestaurado = ConteudoChefe.fromJson(
        _redecodificar(chefeConteudo.toJson()),
      );
      expect(chefeRestaurado, chefeConteudo);
      expect(chefeRestaurado.hashCode, chefeConteudo.hashCode);
      expect(chefeRestaurado.nome, monstroConteudo.nome);
      expect(chefeRestaurado.falaDerrota, monstroConteudo.falaDerrota);

      final chefePlano = ConteudoChefe.fromJson({
        ...monstroConteudo.toJson(),
        'falasFases': chefeConteudo.falasFases,
      });
      expect(chefePlano, chefeConteudo);

      const nomeItem = NomeItem(
        nome: 'Elmo Cinzento',
        descricao: 'Proteção simples de ferro.',
        efeitoEspecial: EfeitoItem.espinhos,
        icone: 'elmo',
      );
      final nomeItemRestaurado = NomeItem.fromJson(
        _redecodificar(nomeItem.toJson()),
      );
      expect(nomeItemRestaurado, nomeItem);
      expect(nomeItemRestaurado.hashCode, nomeItem.hashCode);

      for (final efeito in EfeitoFeitico.values) {
        for (final potencia in Potencia.values) {
          final veredito = Veredito(
            interpretacao: 'Chama cortante',
            efeito: efeito,
            elemento: Elemento.raio,
            potencia: potencia,
            criatividade: 4,
            narracao: 'Um clarão corta a sala.',
          );
          final restaurado = Veredito.fromJson(
            _redecodificar(veredito.toJson()),
          );
          expect(restaurado, veredito);
          expect(restaurado.hashCode, veredito.hashCode);
        }
      }
    });

    test('Criatura, Heroi, Equipamento e Monstro fazem ida e volta JSON', () {
      const criatura1 = Criatura(
        conteudo: inicialFogo,
        nivel: 3,
        xp: 12,
        pv: 28,
        recargaForte: 2,
      );
      const criatura2 = Criatura(
        conteudo: inicialGelo,
        nivel: 2,
        xp: 5,
        pv: 20,
      );
      final criaturaRestaurada = Criatura.fromJson(
        _redecodificar(criatura1.toJson()),
      );
      expect(criaturaRestaurada, criatura1);
      expect(criaturaRestaurada.hashCode, criatura1.hashCode);

      const heroi = Heroi(
        equipe: [criatura1, criatura2],
        ativa: 1,
        iscas: 4,
        bonusPv: 10,
        bonusAtq: 2,
        bonusDef: 2,
        equipamento: Equipamento(
          arma: arma,
          armadura: armadura,
          amuleto: amuleto,
        ),
        pocoes: 2,
        mochila: [itemMochila],
        status: [
          StatusAtivo(tipo: TipoStatus.escudo, valor: 6, turnosRestantes: 2),
          StatusAtivo(tipo: TipoStatus.queimando, valor: 2, turnosRestantes: 1),
        ],
        maldicaoAtq: 1,
        maldicaoDef: 2,
        segundaChanceUsada: true,
      );

      final heroiRestaurado = Heroi.fromJson(_redecodificar(heroi.toJson()));
      expect(heroiRestaurado, heroi);
      expect(heroiRestaurado.hashCode, heroi.hashCode);

      final monstro = Monstro(
        conteudo: monstroConteudo,
        pv: 50,
        pvMax: 80,
        atq: 11,
        def: 3,
        status: const [
          StatusAtivo(tipo: TipoStatus.atordoado, turnosRestantes: 1),
        ],
        ehChefe: true,
        fase: Regras.fase2,
        falasChefe: chefeConteudo.falasFases,
      );
      final monstroRestaurado = Monstro.fromJson(
        _redecodificar(monstro.toJson()),
      );
      expect(monstroRestaurado, monstro);
      expect(monstroRestaurado.hashCode, monstro.hashCode);
    });

    test('Sala, Mapa e todos os TipoSala fazem ida e volta JSON', () {
      final salas = [
        const Sala(
          andar: 1,
          coluna: 0,
          tipo: TipoSala.combate,
          ligacoes: [0, 1],
          monstro: monstroConteudo,
          resolvida: true,
        ),
        const Sala(
          andar: 2,
          coluna: 1,
          tipo: TipoSala.evento,
          ligacoes: [1],
          evento: eventoConteudo,
        ),
        const Sala(andar: 3, coluna: 2, tipo: TipoSala.bau, ligacoes: [1, 2]),
        const Sala(andar: 7, coluna: 1, tipo: TipoSala.fogueira, ligacoes: [1]),
        const Sala(
          andar: 8,
          coluna: 1,
          tipo: TipoSala.chefe,
          monstro: monstroConteudo,
        ),
      ];
      final mapa = Mapa(salas: salas);
      final mapaRestaurado = Mapa.fromJson(_redecodificar(mapa.toJson()));
      expect(mapaRestaurado, mapa);
      expect(mapaRestaurado.hashCode, mapa.hashCode);
      expect(mapaRestaurado.salaEm(2, 1), salas[1]);
      expect(mapaRestaurado.salaEm(4, 0), isNull);
    });

    test(
      'Meta, EntradaCodex, RecordeMeta e ConfigJogo fazem ida e volta JSON',
      () {
        const meta = Meta(
          ouro: 145,
          niveisMelhorias: {
            Melhoria.coracaoDePedra: 2,
            Melhoria.bracoForte: 1,
            Melhoria.peleGrossa: 3,
            Melhoria.segundaFaisca: 1,
            Melhoria.mochilaVelha: 1,
          },
          codex: [
            EntradaCodex(
              id: 'codex-1',
              nome: 'Coração de Obsidiana',
              descricao: 'Recusa a primeira queda do portador.',
              efeito: EfeitoItem.segundaChance,
              icone: 'amuleto',
              dataIso: '2026-11-19T12:00:00Z',
            ),
          ],
          especiesVistas: {'Golem de Pudim', 'Brasinha'},
          especiesDomadas: {'Brasinha'},
          recorde: RecordeMeta(
            maiorAndar: 8,
            partidasJogadas: 5,
            vitorias: 2,
            melhorFeiticoNome: 'Muralha de granizo',
            melhorFeiticoEstrelas: 5,
          ),
          config: ConfigJogo(
            reduzirMovimento: true,
            som: false,
            vibracao: true,
            voz: false,
          ),
        );

        final json = meta.toJson();
        expect(json['especiesVistas'], ['Brasinha', 'Golem de Pudim']);
        expect(json['especiesDomadas'], ['Brasinha']);

        final metaRestaurada = Meta.fromJson(_redecodificar(json));
        expect(metaRestaurada, meta);
        expect(metaRestaurada.hashCode, meta.hashCode);
        expect(metaRestaurada.nivelDe(Melhoria.coracaoDePedra), 2);
        expect(const Meta.inicial(), const Meta());

        final semCamposBestiario = Map<String, dynamic>.from(json)
          ..remove('especiesVistas')
          ..remove('especiesDomadas');
        final migrada = Meta.fromJson(_redecodificar(semCamposBestiario));
        expect(migrada.especiesVistas, isEmpty);
        expect(migrada.especiesDomadas, isEmpty);
      },
    );

    test('Partida faz ida e volta JSON preservando salaAtual e chefe', () {
      const sala1 = Sala(
        andar: 1,
        coluna: 1,
        tipo: TipoSala.combate,
        ligacoes: [0, 1, 2],
        monstro: monstroConteudo,
      );
      const partida = Partida(
        semente: 42,
        contadorRng: 17,
        mapa: Mapa(salas: [sala1]),
        salaAtualAndar: 1,
        salaAtualColuna: 1,
        heroi: Heroi(
          equipe: [Criatura(conteudo: inicialFogo, pv: 25)],
          equipamento: Equipamento(arma: arma),
        ),
        ouroGanho: 34,
        feiticosMarcantes: ['Espinho de gelo vivo'],
        monstrosDerrotados: ['Goblin de Pedra'],
        feiticosRestantes: 2,
        chefe: chefeConteudo,
        terminada: false,
      );

      final restaurada = Partida.fromJson(_redecodificar(partida.toJson()));
      expect(restaurada, partida);
      expect(restaurada.hashCode, partida.hashCode);
      expect(restaurada.salaAtual, sala1);
    });
  });

  group('Heroi cálculos e getters', () {
    test(
      'calcula pvMax, atqEfetivo e defEfetiva com Taverna e equipamento',
      () {
        const heroi = Heroi(
          bonusPv: 3 * Regras.bonusPvCoracaoDePedra,
          bonusAtq: 2 * Regras.bonusAtqBracoForte,
          bonusDef: 1 * Regras.bonusDefPeleGrossa,
          equipamento: Equipamento(
            arma: arma,
            armadura: armadura,
            amuleto: amuleto,
          ),
          maldicaoAtq: 2,
          maldicaoDef: 1,
        );

        expect(heroi.pvMax, 45 + amuleto.bonus * Regras.multiplicadorAmuleto);
        expect(heroi.atqEfetivo, 7 + arma.bonus - 2);
        expect(heroi.defEfetiva, 2 + armadura.bonus - 1);
      },
    );

    test('maldições respeitam pisos de atqMinimo e defMinimo', () {
      const heroi = Heroi(maldicaoAtq: 50, maldicaoDef: 50);

      expect(heroi.atqEfetivo, Regras.atqMinimo);
      expect(heroi.defEfetiva, Regras.defMinimo);
    });

    test(
      'temEfeito verifica apenas itens equipados e ignora EfeitoItem.nenhum',
      () {
        const heroi = Heroi(
          equipamento: Equipamento(
            arma: arma,
            armadura: armadura,
            amuleto: amuleto,
          ),
          mochila: [itemMochila],
        );

        expect(heroi.temEfeito(EfeitoItem.queimar), isTrue);
        expect(heroi.temEfeito(EfeitoItem.segundaChance), isTrue);
        expect(heroi.temEfeito(EfeitoItem.rouboVida), isFalse);
        expect(heroi.temEfeito(EfeitoItem.sorte), isFalse);
        expect(heroi.temEfeito(EfeitoItem.nenhum), isFalse);
      },
    );

    test('escudoAtual soma apenas os escudos ativos em status', () {
      const heroi = Heroi(
        status: [
          StatusAtivo(tipo: TipoStatus.escudo, valor: 4, turnosRestantes: 1),
          StatusAtivo(tipo: TipoStatus.queimando, valor: 3, turnosRestantes: 2),
          StatusAtivo(tipo: TipoStatus.escudo, valor: 5, turnosRestantes: 2),
          StatusAtivo(
            tipo: TipoStatus.enfraquecido,
            valor: 9,
            turnosRestantes: 2,
          ),
        ],
      );

      expect(heroi.escudoAtual, 9);
    });

    test('XP e subida de nível elevam pvMax, atq, def e curam diferença', () {
      const c = Criatura(conteudo: inicialFogo, nivel: 1, xp: 0, pv: 20);
      final up = c.ganharXp(Regras.xpParaNivel(1) + 5);
      expect(up.nivel, 2);
      expect(up.xp, 5);
      expect(up.pvMax, Regras.pvCriatura(2));
      expect(up.pv, 20 + (Regras.pvCriatura(2) - Regras.pvCriatura(1)));
      expect(up.atq, Regras.atqCriatura(2));
      expect(up.def, Regras.defCriatura(2));

      final domador = Heroi(
        equipe: [
          const Criatura(conteudo: inicialFogo, pv: 25),
          const Criatura(conteudo: inicialGelo, pv: 20),
          const Criatura(conteudo: inicialTerra, pv: 0),
        ],
      );
      final posXp = domador.aplicarXpVitoria(2);
      expect(posXp.equipe[0].nivel, 2);
      expect(posXp.equipe[1].xp, Regras.xpVitoria(2) ~/ Regras.divisorXpBanco);
      expect(posXp.equipe[2].xp, 0);
    });
  });

  group('copyWith com campos anuláveis', () {
    test('permite limpar campos opcionais passando null explicitamente', () {
      const equip = Equipamento(
        arma: arma,
        armadura: armadura,
        amuleto: amuleto,
      );
      expect(equip.copyWith(), equip);
      expect(
        equip.copyWith(arma: null, amuleto: null),
        const Equipamento(armadura: armadura),
      );

      const sala = Sala(
        andar: 1,
        coluna: 0,
        tipo: TipoSala.combate,
        monstro: monstroConteudo,
        evento: eventoConteudo,
      );
      expect(sala.copyWith(), sala);
      expect(
        sala.copyWith(monstro: null, evento: null),
        const Sala(andar: 1, coluna: 0, tipo: TipoSala.combate),
      );

      const recorde = RecordeMeta(
        maiorAndar: 4,
        melhorFeiticoNome: 'Raio Solar',
        melhorFeiticoEstrelas: 5,
      );
      expect(recorde.copyWith(), recorde);
      expect(
        recorde.copyWith(melhorFeiticoNome: null),
        const RecordeMeta(maiorAndar: 4, melhorFeiticoEstrelas: 5),
      );

      const partida = Partida(
        semente: 99,
        mapa: Mapa(),
        salaAtualAndar: 2,
        salaAtualColuna: 1,
        heroi: Heroi.inicial(),
        chefe: chefeConteudo,
      );
      expect(partida.copyWith(), partida);
      expect(
        partida.copyWith(
          salaAtualAndar: null,
          salaAtualColuna: null,
          chefe: null,
        ),
        const Partida(semente: 99, mapa: Mapa(), heroi: Heroi.inicial()),
      );
    });
  });
}
