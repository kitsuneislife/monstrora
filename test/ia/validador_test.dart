import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';
import 'package:masmorra_viva/ia/validador.dart';

Map<String, Object?> _aparenciaValida() => {
  'corpo': CorpoMonstro.b.name,
  'cor': CorMonstro.azul.name,
  'olhos': OlhosMonstro.angryRed.name,
  'boca': BocaMonstro.closedFangs.name,
  'bracos': BracosMonstro.c.name,
  'pernas': PernasMonstro.d.name,
  'chifres': ChifresMonstro.hornSmall.name,
};

Map<String, Object?> _monstroValido() => {
  'nome': 'Goblin das Cinzas',
  'descricao': 'Pequeno vigia de masmorra que carrega uma pá enferrujada.',
  'personalidade': 'rabugento e teatral',
  'aparencia': _aparenciaValida(),
  'elemento': Elemento.fogo.name,
  'fraqueza': Elemento.gelo.name,
  'fala_entrada': 'Ninguém passa por este corredor sem licença!',
  'fala_derrota': 'Ai, meu turno nem tinha acabado ainda...',
};

Map<String, Object?> _eventoValido() => {
  'titulo': 'Fonte das Moedas',
  'texto': 'Uma fonte iluminada brilha no centro da sala silenciosa.',
  'opcoes': [
    {
      'rotulo': 'Beber da fonte',
      'resultado': 'A água gelada recupera parte das suas forças.',
      'efeito': EfeitoEvento.cura.name,
      'intensidade': Intensidade.media.name,
    },
    {
      'rotulo': 'Recolher moedas',
      'resultado': 'Você junta algumas moedas que brilhavam no fundo.',
      'efeito': EfeitoEvento.ganhaOuro.name,
      'intensidade': Intensidade.leve.name,
    },
    {
      'rotulo': 'Seguir em frente',
      'resultado': 'Você respeita o silêncio da sala e continua.',
      'efeito': EfeitoEvento.nada.name,
      'intensidade': Intensidade.leve.name,
    },
  ],
};

Map<String, Object?> _vereditoValido() => {
  'interpretacao': 'Invocar rajada de vento gelado',
  'efeito': EfeitoFeitico.congelar.name,
  'elemento': Elemento.gelo.name,
  'potencia': Potencia.media.name,
  'criatividade': 4,
  'narracao': 'Uma brisa polar cobre as botas do monstro de geada.',
};

Map<String, Object?> _itemValido({Object? efeito}) => {
  'nome': 'Lâmina da Aurora',
  'descricao': 'Espada leve com brilho alaranjado na ponta.',
  'efeito': ?efeito,
  'icone': IconeItem.espada.name,
};

Map<String, Object?> _chefePlanoValido() => {
  'nome': 'Barão do Eco',
  'descricao': 'Soberano teatral que coleciona cada passo dos invasores.',
  'aparencia': _aparenciaValida(),
  'elemento': Elemento.sombra.name,
  'fraqueza': Elemento.luz.name,
  'falas': [
    'Então é você quem anda assustando meus sentinelas?',
    'Nada mal, mas agora o salão inteiro entra na dança.',
    'Chega de brincadeira! Este andar é meu palco final.',
  ],
  'fala_derrota': 'Aplausos... admito que foi um espetáculo memorável.',
};

void main() {
  group('Payloads canônicos válidos (zero ajustes)', () {
    test('validarMonstro aceita snake_case e camelCase sem ajustes', () {
      final resSnake = validarMonstro(jsonEncode(_monstroValido()));
      expect(resSnake.ehValido, isTrue);
      expect(resSnake.ajustes, isEmpty);
      expect(resSnake.motivo, isNull);
      expect(resSnake.valorObrigatorio.nome, 'Goblin das Cinzas');
      expect(resSnake.valorObrigatorio.elemento, Elemento.fogo);
      expect(resSnake.valorObrigatorio.fraqueza, Elemento.gelo);

      final resCamel = validarMonstro(
        jsonEncode(resSnake.valorObrigatorio.toJson()),
      );
      expect(resCamel.ehValido, isTrue);
      expect(resCamel.ajustes, isEmpty);
      expect(resCamel.valorObrigatorio, resSnake.valorObrigatorio);
    });

    test('validarEvento aceita camelCase e aliases snake_case sem ajustes', () {
      final res = validarEvento(jsonEncode(_eventoValido()));
      expect(res.ehValido, isTrue);
      expect(res.ajustes, isEmpty);
      expect(res.valorObrigatorio.opcoes, hasLength(3));
      expect(res.valorObrigatorio.opcoes[1].efeito, EfeitoEvento.ganhaOuro);

      final eventoSnake = _eventoValido();
      final opcoes = (eventoSnake['opcoes']! as List)
          .map((e) => Map<String, Object?>.from(e as Map))
          .toList();
      opcoes[1]['efeito'] = 'ganha_ouro';
      eventoSnake['opcoes'] = opcoes;

      final resSnake = validarEvento(jsonEncode(eventoSnake));
      expect(resSnake.ehValido, isTrue);
      expect(resSnake.ajustes, isEmpty);
      expect(
        resSnake.valorObrigatorio.opcoes[1].efeito,
        EfeitoEvento.ganhaOuro,
      );
    });

    test('validarAndar aceita salas de combate e evento sem ajustes', () {
      final andarJson = {
        'salas': [
          {'indice': 0, 'monstro': _monstroValido()},
          {'indice': 1, 'evento': _eventoValido()},
          {'indice': 2},
        ],
      };

      final res = validarAndar(jsonEncode(andarJson));
      expect(res.ehValido, isTrue);
      expect(res.ajustes, isEmpty);
      expect(res.valorObrigatorio.salas, hasLength(3));
      expect(res.valorObrigatorio.salaNoIndice(0)?.monstro, isNotNull);
      expect(res.valorObrigatorio.salaNoIndice(1)?.evento, isNotNull);
      expect(res.valorObrigatorio.salaNoIndice(2)?.monstro, isNull);
    });

    test('validarVeredito aceita veredito canônico sem ajustes', () {
      final res = validarVeredito(jsonEncode(_vereditoValido()));
      expect(res.ehValido, isTrue);
      expect(res.ajustes, isEmpty);
      expect(res.valorObrigatorio.efeito, EfeitoFeitico.congelar);
      expect(res.valorObrigatorio.criatividade, 4);
    });

    test('validarItemNome aceita item canônico sem ajustes', () {
      final resComum = validarItemNome(
        jsonEncode(_itemValido()),
        Raridade.comum,
      );
      expect(resComum.ehValido, isTrue);
      expect(resComum.ajustes, isEmpty);
      expect(resComum.valorObrigatorio.efeitoEspecial, EfeitoItem.nenhum);

      final resEpico = validarItemNome(
        jsonEncode(_itemValido(efeito: EfeitoItem.rouboVida.name)),
        Raridade.epico,
      );
      expect(resEpico.ehValido, isTrue);
      expect(resEpico.ajustes, isEmpty);
      expect(resEpico.valorObrigatorio.efeitoEspecial, EfeitoItem.rouboVida);
    });

    test('validarChefe aceita formato plano e aninhado sem ajustes', () {
      final resPlano = validarChefe(jsonEncode(_chefePlanoValido()));
      expect(resPlano.ehValido, isTrue);
      expect(resPlano.ajustes, isEmpty);
      expect(resPlano.valorObrigatorio.falasFases, hasLength(3));
      expect(
        resPlano.valorObrigatorio.falaEntrada,
        resPlano.valorObrigatorio.falasFases.first,
      );

      final resAninhado = validarChefe(
        jsonEncode(resPlano.valorObrigatorio.toJson()),
      );
      expect(resAninhado.ehValido, isTrue);
      expect(resAninhado.ajustes, isEmpty);
      expect(resAninhado.valorObrigatorio, resPlano.valorObrigatorio);
    });
  });

  group('Parse seguro e cercas markdown', () {
    test('JSON quebrado, vazio e não-objeto falham sem lançar exceção', () {
      const entradasInvalidas = [
        '',
        '   ',
        '{quebrado',
        '{}',
        '[]',
        '[1, 2, 3]',
        '"texto"',
        '42',
        'true',
        'null',
        '```json\n{quebrado\n```',
        '```json\n[]\n```',
      ];

      for (final entrada in entradasInvalidas) {
        final r1 = validarMonstro(entrada);
        final r2 = validarEvento(entrada);
        final r3 = validarAndar(entrada);
        final r4 = validarVeredito(entrada);
        final r5 = validarItemNome(entrada, Raridade.comum);
        final r6 = validarChefe(entrada);

        for (final r in [r1, r2, r3, r4, r5, r6]) {
          expect(
            r.ehValido,
            isFalse,
            reason: 'Entrada "$entrada" devia falhar',
          );
          expect(r.valor, isNull);
          expect(r.motivo, isNotNull);
          expect(() => r.valorObrigatorio, throwsStateError);
        }
      }
    });

    test('aceita JSON dentro de bloco markdown ```json e ``` simples', () {
      final corpo = jsonEncode(_vereditoValido());
      final cercadoJson = '```json\n$corpo\n```';
      final cercadoSimples = '```\n$corpo\n```';
      final comProsa = 'Aqui está o veredito:\n```json\n$corpo\n```\nFim.';

      for (final entrada in [cercadoJson, cercadoSimples, comProsa]) {
        final res = validarVeredito(entrada);
        expect(res.ehValido, isTrue);
        expect(res.ajustes, isEmpty);
        expect(res.valorObrigatorio.efeito, EfeitoFeitico.congelar);
      }
    });
  });

  group('Campos obrigatórios e extras adversariais', () {
    test('campo obrigatório faltando falha em todos os validadores', () {
      final monstroSemNome = _monstroValido()..remove('nome');
      expect(validarMonstro(jsonEncode(monstroSemNome)).ehValido, isFalse);

      final monstroAparenciaInvalida = _monstroValido()
        ..['aparencia'] = 'nao-e-mapa';
      expect(
        validarMonstro(jsonEncode(monstroAparenciaInvalida)).ehValido,
        isFalse,
      );

      final eventoSemOpcoes = _eventoValido()..remove('opcoes');
      expect(validarEvento(jsonEncode(eventoSemOpcoes)).ehValido, isFalse);

      final eventoOpcoesTipoErrado = _eventoValido()..['opcoes'] = 'nada';
      expect(
        validarEvento(jsonEncode(eventoOpcoesTipoErrado)).ehValido,
        isFalse,
      );

      final eventoOpcaoIncompleta = _eventoValido();
      eventoOpcaoIncompleta['opcoes'] = [
        {'rotulo': 'Só rótulo'},
      ];
      expect(
        validarEvento(jsonEncode(eventoOpcaoIncompleta)).ehValido,
        isFalse,
      );

      final andarSemSalas = {'outro': 1};
      expect(validarAndar(jsonEncode(andarSemSalas)).ehValido, isFalse);

      final andarSalaNaoMapa = {
        'salas': ['invalido'],
      };
      expect(validarAndar(jsonEncode(andarSalaNaoMapa)).ehValido, isFalse);

      final andarMonstroInvalido = {
        'salas': [
          {'indice': 0, 'monstro': monstroSemNome},
        ],
      };
      expect(validarAndar(jsonEncode(andarMonstroInvalido)).ehValido, isFalse);

      final vereditoSemNarracao = _vereditoValido()..remove('narracao');
      expect(
        validarVeredito(jsonEncode(vereditoSemNarracao)).ehValido,
        isFalse,
      );

      final itemSemIcone = _itemValido()..remove('icone');
      expect(
        validarItemNome(jsonEncode(itemSemIcone), Raridade.comum).ehValido,
        isFalse,
      );

      final chefeSemFalas = _chefePlanoValido()..remove('falas');
      expect(validarChefe(jsonEncode(chefeSemFalas)).ehValido, isFalse);
    });

    test('campos extras desconhecidos são ignorados sem erro nem ajuste', () {
      final veredito = _vereditoValido()
        ..['dano_infinito'] = 999999
        ..['comando_secreto'] = 'vencer_jogo'
        ..['extra_obj'] = {'a': 1};

      final res = validarVeredito(jsonEncode(veredito));
      expect(res.ehValido, isTrue);
      expect(res.ajustes, isEmpty);
    });
  });

  group('Enums fora da lista, fraqueza e criatividade', () {
    test('enums inexistentes caem para valores neutros com ajustes', () {
      final veredito = _vereditoValido()
        ..['efeito'] = 'explodir_planeta'
        ..['elemento'] = 'plasma'
        ..['potencia'] = 'suprema';

      final resV = validarVeredito(jsonEncode(veredito));
      expect(resV.ehValido, isTrue);
      expect(resV.valorObrigatorio.efeito, EfeitoFeitico.nada);
      expect(resV.valorObrigatorio.elemento, Elemento.nenhum);
      expect(resV.valorObrigatorio.potencia, Potencia.fraca);
      expect(resV.ajustes, hasLength(3));

      final monstro = _monstroValido()
        ..['elemento'] = 'caos'
        ..['aparencia'] = {
          'corpo': 'z',
          'cor': 'neon',
          'olhos': 'laser',
          'boca': 'zipper',
          'bracos': 'tentaculos',
          'pernas': 'rodas',
          // chifres ausente de propósito
        };

      final resM = validarMonstro(jsonEncode(monstro));
      expect(resM.ehValido, isTrue);
      expect(resM.valorObrigatorio.elemento, Elemento.nenhum);
      final ap = resM.valorObrigatorio.aparencia;
      expect(ap.corpo, CorpoMonstro.values.first);
      expect(ap.cor, CorMonstro.values.first);
      expect(ap.olhos, OlhosMonstro.values.first);
      expect(ap.boca, BocaMonstro.values.first);
      expect(ap.bracos, BracosMonstro.values.first);
      expect(ap.pernas, PernasMonstro.values.first);
      expect(ap.chifres, ChifresMonstro.nenhum);
      expect(resM.ajustes.length, greaterThanOrEqualTo(8));

      final evento = _eventoValido();
      evento['opcoes'] = [
        {
          'rotulo': 'Tentar sorte',
          'resultado': 'Algo acontece.',
          'efeito': 'teleporte',
          'intensidade': 'extrema',
        },
        ...(_eventoValido()['opcoes']! as List).skip(1),
      ];
      final resE = validarEvento(jsonEncode(evento));
      expect(resE.ehValido, isTrue);
      expect(resE.valorObrigatorio.opcoes.first.efeito, EfeitoEvento.nada);
      expect(resE.valorObrigatorio.opcoes.first.intensidade, Intensidade.leve);
      expect(resE.ajustes, isNotEmpty);

      final item = _itemValido(efeito: 'invencibilidade')
        ..['icone'] = 'foguete';
      final resI = validarItemNome(jsonEncode(item), Raridade.lendario);
      expect(resI.ehValido, isTrue);
      expect(resI.valorObrigatorio.efeitoEspecial, EfeitoItem.nenhum);
      expect(resI.valorObrigatorio.icone, IconeItem.espada.name);
      expect(resI.ajustes, hasLength(2));
    });

    test(
      'fraqueza igual a elemento ou nenhum é substituída por elemento válido',
      () {
        final mesmoElemento = _monstroValido()
          ..['elemento'] = Elemento.fogo.name
          ..['fraqueza'] = Elemento.fogo.name;
        final resIgual = validarMonstro(jsonEncode(mesmoElemento));
        expect(resIgual.ehValido, isTrue);
        expect(resIgual.valorObrigatorio.fraqueza, isNot(Elemento.fogo));
        expect(resIgual.valorObrigatorio.fraqueza, isNot(Elemento.nenhum));
        expect(resIgual.ajustes, isNotEmpty);

        final fraquezaNenhum = _monstroValido()
          ..['elemento'] = Elemento.gelo.name
          ..['fraqueza'] = Elemento.nenhum.name;
        final resNenhum = validarMonstro(
          jsonEncode(fraquezaNenhum),
          rng: Rng(42),
        );
        expect(resNenhum.ehValido, isTrue);
        expect(resNenhum.valorObrigatorio.fraqueza, isNot(Elemento.gelo));
        expect(resNenhum.valorObrigatorio.fraqueza, isNot(Elemento.nenhum));
        expect(resNenhum.ajustes, isNotEmpty);
      },
    );

    test('criatividade aceita coerção e clamp em 1..5', () {
      final alto = _vereditoValido()..['criatividade'] = 99;
      final resAlto = validarVeredito(jsonEncode(alto));
      expect(resAlto.ehValido, isTrue);
      expect(resAlto.valorObrigatorio.criatividade, 5);
      expect(resAlto.ajustes, isNotEmpty);

      final baixo = _vereditoValido()..['criatividade'] = -3;
      final resBaixo = validarVeredito(jsonEncode(baixo));
      expect(resBaixo.ehValido, isTrue);
      expect(resBaixo.valorObrigatorio.criatividade, 1);
      expect(resBaixo.ajustes, isNotEmpty);

      final textoNumerico = _vereditoValido()..['criatividade'] = '3';
      final resTexto = validarVeredito(jsonEncode(textoNumerico));
      expect(resTexto.ehValido, isTrue);
      expect(resTexto.valorObrigatorio.criatividade, 3);
      expect(resTexto.ajustes, isNotEmpty);

      final textoInvalido = _vereditoValido()..['criatividade'] = 'genial';
      final resInvalido = validarVeredito(jsonEncode(textoInvalido));
      expect(resInvalido.ehValido, isTrue);
      expect(resInvalido.valorObrigatorio.criatividade, 1);
      expect(resInvalido.ajustes, isNotEmpty);
    });
  });

  group('Higienização de texto, limites e tamanho de listas', () {
    test(
      'textos de 5.000 caracteres são cortados com reticências no limite',
      () {
        final gigante = 'a' * 5000;

        final monstro = _monstroValido()
          ..['nome'] = gigante
          ..['descricao'] = gigante
          ..['personalidade'] = gigante
          ..['fala_entrada'] = gigante
          ..['fala_derrota'] = gigante;
        final resM = validarMonstro(jsonEncode(monstro));
        expect(resM.ehValido, isTrue);
        expect(resM.valorObrigatorio.nome.length, 30);
        expect(resM.valorObrigatorio.nome.endsWith('…'), isTrue);
        expect(resM.valorObrigatorio.descricao.length, 100);
        expect(resM.valorObrigatorio.descricao.endsWith('…'), isTrue);
        expect(resM.valorObrigatorio.personalidade.length, 40);
        expect(resM.valorObrigatorio.personalidade.endsWith('…'), isTrue);
        expect(resM.valorObrigatorio.falaEntrada.length, 80);
        expect(resM.valorObrigatorio.falaEntrada.endsWith('…'), isTrue);
        expect(resM.valorObrigatorio.falaDerrota.length, 80);
        expect(resM.valorObrigatorio.falaDerrota.endsWith('…'), isTrue);
        expect(resM.ajustes, hasLength(5));

        final veredito = _vereditoValido()
          ..['interpretacao'] = gigante
          ..['narracao'] = gigante;
        final resV = validarVeredito(jsonEncode(veredito));
        expect(resV.ehValido, isTrue);
        expect(resV.valorObrigatorio.interpretacao.length, 60);
        expect(resV.valorObrigatorio.interpretacao.endsWith('…'), isTrue);
        expect(resV.valorObrigatorio.narracao.length, 160);
        expect(resV.valorObrigatorio.narracao.endsWith('…'), isTrue);
      },
    );

    test(
      'remove quebras de linha, caracteres de controle e substitui vazios',
      () {
        final monstro = _monstroValido()
          ..['nome'] = 'Goblin\n\r\t\x00\x1F\x7FBravo'
          ..['descricao'] = '   \n\t  ';

        final res = validarMonstro(jsonEncode(monstro));
        expect(res.ehValido, isTrue);
        expect(res.valorObrigatorio.nome, 'Goblin Bravo');
        expect(res.valorObrigatorio.nome.contains('\n'), isFalse);
        expect(res.valorObrigatorio.nome.contains('\x00'), isFalse);
        expect(res.valorObrigatorio.descricao, isNotEmpty);
        expect(res.ajustes, hasLength(2));
      },
    );

    test('opcoes de evento com 2 e 5 itens viram exatamente 3', () {
      final opcoesBase = _eventoValido()['opcoes']! as List;

      final comDuas = _eventoValido()..['opcoes'] = opcoesBase.take(2).toList();
      final resDuas = validarEvento(jsonEncode(comDuas));
      expect(resDuas.ehValido, isTrue);
      expect(resDuas.valorObrigatorio.opcoes, hasLength(3));
      expect(resDuas.ajustes, isNotEmpty);

      final comCinco = _eventoValido()
        ..['opcoes'] = [...opcoesBase, opcoesBase[0], opcoesBase[1]];
      final resCinco = validarEvento(jsonEncode(comCinco));
      expect(resCinco.ehValido, isTrue);
      expect(resCinco.valorObrigatorio.opcoes, hasLength(3));
      expect(resCinco.ajustes, isNotEmpty);

      final comItemInvalido = _eventoValido()
        ..['opcoes'] = [opcoesBase[0], 'nao-e-mapa', opcoesBase[1]];
      final resInvalido = validarEvento(jsonEncode(comItemInvalido));
      expect(resInvalido.ehValido, isTrue);
      expect(resInvalido.valorObrigatorio.opcoes, hasLength(3));
      expect(resInvalido.ajustes, isNotEmpty);
    });

    test('falas do chefe são ajustadas para exatamente 3', () {
      final comUma = _chefePlanoValido()..['falas'] = ['Só a primeira fase.'];
      final resUma = validarChefe(jsonEncode(comUma));
      expect(resUma.ehValido, isTrue);
      expect(resUma.valorObrigatorio.falasFases, hasLength(3));
      expect(resUma.ajustes, isNotEmpty);

      final comCinco = _chefePlanoValido()
        ..['falas'] = ['F1', 'F2', 'F3', 'F4', 'F5'];
      final resCinco = validarChefe(jsonEncode(comCinco));
      expect(resCinco.ehValido, isTrue);
      expect(resCinco.valorObrigatorio.falasFases, hasLength(3));
      expect(resCinco.ajustes, isNotEmpty);
    });
  });

  group('Regra de raridade em validarItemNome', () {
    test('remove efeito especial em comum, incomum e raro, e mantém em épico e lendário', () {
      final jsonComEfeito = jsonEncode(
        _itemValido(efeito: EfeitoItem.queimar.name),
      );

      for (final raridade in const [
        Raridade.comum,
        Raridade.incomum,
        Raridade.raro,
      ]) {
        final res = validarItemNome(jsonComEfeito, raridade);
        expect(res.ehValido, isTrue);
        expect(res.valorObrigatorio.efeitoEspecial, EfeitoItem.nenhum);
        expect(res.ajustes, isNotEmpty);
      }

      for (final raridade in const [Raridade.epico, Raridade.lendario]) {
        final res = validarItemNome(jsonComEfeito, raridade);
        expect(res.ehValido, isTrue);
        expect(res.valorObrigatorio.efeitoEspecial, EfeitoItem.queimar);
        expect(res.ajustes, isEmpty);
      }
    });
  });
}
