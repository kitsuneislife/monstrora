import 'dart:convert';
import 'dart:io';

// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/recursos.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/cliente_llm.dart';
import 'package:masmorra_viva/ia/config_ia.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ia/fonte_remota.dart';
import 'package:masmorra_viva/ia/log_ia.dart';
import 'package:masmorra_viva/ia/prompts.dart';
import 'package:masmorra_viva/ia/schemas.dart';

class ChamadaRegistrada {
  const ChamadaRegistrada({
    required this.sistema,
    required this.prompt,
    required this.nomeSchema,
    required this.schema,
    required this.temperatura,
  });

  final String sistema;
  final String prompt;
  final String nomeSchema;
  final Map<String, Object?> schema;
  final double temperatura;
}

class ClienteFalso implements ClienteLlm {
  ClienteFalso({this.resposta = '{}', this.erro, this.atraso = Duration.zero});

  String resposta;
  Object? erro;
  Duration atraso;
  final List<ChamadaRegistrada> chamadas = <ChamadaRegistrada>[];

  @override
  Future<String> gerarJson({
    required String sistema,
    required String prompt,
    required String nomeSchema,
    required Map<String, Object?> schema,
    required double temperatura,
  }) async {
    chamadas.add(
      ChamadaRegistrada(
        sistema: sistema,
        prompt: prompt,
        nomeSchema: nomeSchema,
        schema: schema,
        temperatura: temperatura,
      ),
    );
    if (atraso > Duration.zero) {
      await Future<void>.delayed(atraso);
    }
    if (erro != null) {
      throw erro!;
    }
    return resposta;
  }
}

Map<String, Object?> _monstroJson({
  String nome = 'Golem de Pudim',
  String elemento = 'fogo',
  String fraqueza = 'gelo',
}) => <String, Object?>{
  'nome': nome,
  'descricao': 'Um golem trêmulo com cheiro de caramelo queimado.',
  'personalidade': 'dramático e adocicado',
  'aparencia': <String, Object?>{
    'corpo': CorpoMonstro.a.name,
    'cor': CorMonstro.amarelo.name,
    'olhos': OlhosMonstro.angryBlue.name,
    'boca': BocaMonstro.a.name,
    'bracos': BracosMonstro.a.name,
    'pernas': PernasMonstro.a.name,
    'chifres': ChifresMonstro.nenhum.name,
  },
  'elemento': elemento,
  'fraqueza': fraqueza,
  'fala_entrada': 'Vou te cobrir de calda!',
  'fala_derrota': 'Derreti antes da sobremesa...',
};

Map<String, Object?> _eventoJson({String titulo = 'Balança Falante'}) =>
    <String, Object?>{
      'titulo': titulo,
      'texto': 'Uma balança de latão pede uma moeda para revelar um segredo.',
      'opcoes': <Map<String, Object?>>[
        <String, Object?>{
          'rotulo': 'Colocar moeda',
          'resultado': 'A balança tilinta e devolve duas moedas brilhantes.',
          'efeito': 'ganha_ouro',
          'intensidade': 'leve',
        },
        <String, Object?>{
          'rotulo': 'Sussurrar elogio',
          'resultado': 'Ela cora e sopra uma brisa revigorante.',
          'efeito': 'cura',
          'intensidade': 'leve',
        },
        <String, Object?>{
          'rotulo': 'Ignorar',
          'resultado': 'Você segue pelo corredor sem olhar para trás.',
          'efeito': 'nada',
          'intensidade': 'leve',
        },
      ],
    };

const ConteudoMonstro _monstroContexto = ConteudoMonstro(
  nome: 'Slime de Canela',
  descricao: 'Gelatina perfumada que quica pelos corredores.',
  personalidade: 'animado',
  aparencia: AparenciaMonstro(
    corpo: CorpoMonstro.b,
    cor: CorMonstro.vermelho,
    olhos: OlhosMonstro.angryBlue,
    boca: BocaMonstro.a,
    bracos: BracosMonstro.a,
    pernas: PernasMonstro.a,
  ),
  elemento: Elemento.fogo,
  fraqueza: Elemento.gelo,
  falaEntrada: 'Sinta o aroma!',
  falaDerrota: 'Virei calda...',
);

const ContextoFeitico _contextoFeitico = ContextoFeitico(
  texto: 'Conjuro uma chuva de cubos de gelo aromáticos',
  monstro: _monstroContexto,
  pvHeroi: 26,
  pvMonstro: 14,
  andar: 2,
);

const ItemSorteado _itemComum = ItemSorteado(
  slot: Slot.arma,
  raridade: Raridade.comum,
  bonus: 2,
);

const ItemSorteado _itemEpico = ItemSorteado(
  slot: Slot.arma,
  raridade: Raridade.epico,
  bonus: 5,
  efeitoEspecial: EfeitoItem.queimar,
);

const ResumoPartida _resumoPartida = ResumoPartida(
  itens: <String>['Espada de Canela'],
  feiticosMarcantes: <String>['Chuva de pombos'],
  monstrosDerrotados: <String>['Goblin de Ferro'],
  tema: 'Cozinha Arcana',
);

void main() {
  late String fallbackJson;

  setUpAll(() {
    fallbackJson = File('assets/fallback.json').readAsStringSync();
  });

  FonteLocal criarLocal([int seed = 42]) => FonteLocal(fallbackJson, Rng(seed));

  group('FonteRemota - respostas válidas e normalização', () {
    test('gerarAndar valida resposta remota, usa tempConteudo e registra OrigemIa.remota', () async {
      final log = LogIa();
      final nomeGigante = 'Golem ${'X' * 80}';
      final cliente = ClienteFalso(
        resposta: jsonEncode(<String, Object?>{
          'salas': <Map<String, Object?>>[
            <String, Object?>{
              'indice': 0,
              'monstro': _monstroJson(
                nome: nomeGigante,
                elemento: 'fogo',
                fraqueza: 'fogo',
              ),
              'evento': null,
            },
            <String, Object?>{
              'indice': 1,
              'monstro': null,
              'evento': _eventoJson(),
            },
          ],
        }),
      );
      final fonte = FonteRemota(
        cliente: cliente,
        local: criarLocal(),
        log: log,
      );
      const contexto = ContextoAndar(
        andar: 2,
        tema: 'Cozinha Arcana',
        tiposDasSalas: <int, TipoSala>{
          0: TipoSala.combate,
          1: TipoSala.evento,
          2: TipoSala.bau,
        },
      );

      final andar = await fonte.gerarAndar(contexto);

      expect(andar.salas, hasLength(2));
      final monstro = andar.salaNoIndice(0)?.monstro;
      final evento = andar.salaNoIndice(1)?.evento;
      expect(monstro, isNotNull);
      expect(monstro!.nome.length, lessThanOrEqualTo(30));
      expect(monstro.nome.endsWith('…'), isTrue);
      expect(monstro.fraqueza, isNot(monstro.elemento));
      expect(evento, isNotNull);
      expect(evento!.titulo, 'Balança Falante');

      expect(cliente.chamadas, hasLength(1));
      expect(cliente.chamadas.single.sistema, promptSistema);
      expect(cliente.chamadas.single.nomeSchema, 'andar');
      expect(cliente.chamadas.single.schema, schemaAndar);
      expect(cliente.chamadas.single.temperatura, tempConteudo);

      expect(log.entradas, hasLength(1));
      expect(log.entradas.single.chamada, 'gerarAndar');
      expect(log.entradas.single.origem, OrigemIa.remota);
      expect(log.entradas.single.fallback, isFalse);
      expect(log.entradas.single.motivo, isNull);
      expect(log.entradas.single.ms, greaterThanOrEqualTo(0));
    });

    test('gerarAndar preenche salas omitidas ou com tipo trocado usando FonteLocal', () async {
      final log = LogIa();
      final cliente = ClienteFalso(
        resposta: jsonEncode(<String, Object?>{
          'salas': <Map<String, Object?>>[
            // Índice 0 deveria ser combate, mas veio evento trocado.
            <String, Object?>{
              'indice': 0,
              'monstro': null,
              'evento': _eventoJson(titulo: 'Evento Trocado'),
            },
            // Índice 1 (evento) foi omitido pelo LLM.
            // Índice 2 (combate) veio correto.
            <String, Object?>{
              'indice': 2,
              'monstro': _monstroJson(nome: 'Cavaleiro de Torrada'),
              'evento': null,
            },
          ],
        }),
      );
      final fonte = FonteRemota(
        cliente: cliente,
        local: criarLocal(7),
        log: log,
      );
      const contexto = ContextoAndar(
        andar: 3,
        tema: 'Padaria Sombria',
        tiposDasSalas: <int, TipoSala>{
          0: TipoSala.combate,
          1: TipoSala.evento,
          2: TipoSala.combate,
        },
      );

      final andar = await fonte.gerarAndar(contexto);

      expect(andar.salas, hasLength(3));
      expect(andar.salaNoIndice(0)?.monstro, isNotNull);
      expect(andar.salaNoIndice(0)?.evento, isNull);
      expect(andar.salaNoIndice(1)?.evento, isNotNull);
      expect(andar.salaNoIndice(1)?.monstro, isNull);
      expect(andar.salaNoIndice(2)?.monstro?.nome, 'Cavaleiro de Torrada');
      expect(log.entradas.single.origem, OrigemIa.remota);
      expect(log.entradas.single.fallback, isFalse);
    });

    test(
      'julgarFeitico normaliza valores adversariais e usa tempFeitico',
      () async {
        final log = LogIa();
        final cliente = ClienteFalso(
          resposta: jsonEncode(<String, Object?>{
            'interpretacao': 'Feitiço ${'muito longo ' * 20}',
            'efeito': 'dano',
            'elemento': 'gelo',
            'potencia': 'forte',
            'criatividade': 99,
            'narracao': 'Cubos de gelo caem do teto com estilo.',
          }),
        );
        final fonte = FonteRemota(
          cliente: cliente,
          local: criarLocal(),
          log: log,
        );

        final veredito = await fonte.julgarFeitico(_contextoFeitico);

        expect(veredito.efeito, EfeitoFeitico.dano);
        expect(veredito.elemento, Elemento.gelo);
        expect(veredito.potencia, Potencia.forte);
        expect(veredito.criatividade, 5);
        expect(veredito.interpretacao.length, lessThanOrEqualTo(60));
        expect(veredito.interpretacao.endsWith('…'), isTrue);

        expect(cliente.chamadas.single.temperatura, tempFeitico);
        expect(cliente.chamadas.single.nomeSchema, 'veredito');
        expect(cliente.chamadas.single.schema, schemaVeredito);
        expect(log.entradas.single.chamada, 'julgarFeitico');
        expect(log.entradas.single.origem, OrigemIa.remota);
        expect(log.entradas.single.fallback, isFalse);
      },
    );

    test(
      'batizarItem aplica regra de raridade do validador e usa tempConteudo',
      () async {
        final log = LogIa();
        final cliente = ClienteFalso(
          resposta: jsonEncode(<String, Object?>{
            'nome': 'Lâmina do Forno',
            'descricao': 'Espada aquecida por brasas antigas.',
            'efeito': 'queimar',
            'icone': 'espada',
          }),
        );
        final fonte = FonteRemota(
          cliente: cliente,
          local: criarLocal(),
          log: log,
        );

        final comum = await fonte.batizarItem(_itemComum, tema: 'Fornalha');
        final epico = await fonte.batizarItem(_itemEpico, tema: 'Fornalha');

        expect(comum.nome, 'Lâmina do Forno');
        expect(comum.efeitoEspecial, EfeitoItem.nenhum);
        expect(epico.efeitoEspecial, EfeitoItem.queimar);
        expect(cliente.chamadas, hasLength(2));
        expect(cliente.chamadas.first.temperatura, tempConteudo);
        expect(cliente.chamadas.first.nomeSchema, 'item_nome');
        expect(cliente.chamadas.first.schema, schemaItemNome);
        expect(
          log.entradas.every((e) => e.origem == OrigemIa.remota && !e.fallback),
          isTrue,
        );
      },
    );

    test(
      'gerarChefe valida resposta remota, usa tempConteudo e registra log',
      () async {
        final log = LogIa();
        final cliente = ClienteFalso(
          resposta: jsonEncode(<String, Object?>{
            ..._monstroJson(nome: 'Rei do Caldeirão'),
            'falas': <String>[
              'Então foi você que trouxe pombos!',
              'Agora a panela vai ferver!',
              'Última fervura antes da vitória!',
            ],
          }),
        );
        final fonte = FonteRemota(
          cliente: cliente,
          local: criarLocal(),
          log: log,
        );

        final chefe = await fonte.gerarChefe(_resumoPartida);

        expect(chefe.monstro.nome, 'Rei do Caldeirão');
        expect(chefe.falasFases, hasLength(3));
        expect(cliente.chamadas.single.temperatura, tempConteudo);
        expect(cliente.chamadas.single.nomeSchema, 'chefe');
        expect(cliente.chamadas.single.schema, schemaChefe);
        expect(log.entradas.single.chamada, 'gerarChefe');
        expect(log.entradas.single.origem, OrigemIa.remota);
        expect(log.entradas.single.fallback, isFalse);
      },
    );
  });

  group('FonteRemota - fallback automático e registro de motivos', () {
    test('JSON quebrado cai na FonteLocal com motivo json_invalido', () async {
      final log = LogIa();
      final cliente = ClienteFalso(resposta: '{json quebrado');
      final fonte = FonteRemota(
        cliente: cliente,
        local: criarLocal(),
        log: log,
      );

      final veredito = await fonte.julgarFeitico(_contextoFeitico);

      expect(veredito.efeito, EfeitoFeitico.congelar);
      expect(veredito.elemento, Elemento.gelo);
      expect(veredito.potencia, Potencia.fraca);
      expect(veredito.criatividade, 2);
      expect(log.entradas, hasLength(1));
      expect(log.entradas.single.origem, OrigemIa.local);
      expect(log.entradas.single.fallback, isTrue);
      expect(log.entradas.single.motivo, 'json_invalido');
    });

    test('ErroLlm cai na FonteLocal com motivo erro_llm', () async {
      final log = LogIa();
      final cliente = ClienteFalso(
        erro: const ErroLlm('Falha de rede simulada', codigoHttp: 503),
      );
      final fonte = FonteRemota(
        cliente: cliente,
        local: criarLocal(),
        log: log,
      );

      final chefe = await fonte.gerarChefe(_resumoPartida);

      expect(chefe.monstro.nome, isNotEmpty);
      expect(chefe.falasFases, hasLength(3));
      expect(log.entradas, hasLength(1));
      expect(log.entradas.single.chamada, 'gerarChefe');
      expect(log.entradas.single.origem, OrigemIa.local);
      expect(log.entradas.single.fallback, isTrue);
      expect(log.entradas.single.motivo, 'erro_llm');
    });

    test(
      'exceção inesperada cai na FonteLocal com motivo erro_inesperado',
      () async {
        final log = LogIa();
        final cliente = ClienteFalso(erro: StateError('erro inesperado'));
        final fonte = FonteRemota(
          cliente: cliente,
          local: criarLocal(),
          log: log,
        );

        final item = await fonte.batizarItem(_itemEpico);

        expect(item.nome, isNotEmpty);
        expect(item.efeitoEspecial, _itemEpico.efeitoEspecial);
        expect(log.entradas, hasLength(1));
        expect(log.entradas.single.chamada, 'batizarItem');
        expect(log.entradas.single.origem, OrigemIa.local);
        expect(log.entradas.single.fallback, isTrue);
        expect(log.entradas.single.motivo, 'erro_inesperado');
      },
    );

    test(
      'demora de 9 s dispara timeout de 8 s com fakeAsync e cai na FonteLocal',
      () {
        fakeAsync((async) {
          final log = LogIa();
          final cliente = ClienteFalso(
            atraso: const Duration(seconds: 9),
            resposta: jsonEncode(<String, Object?>{
              'interpretacao': 'Tarde demais',
              'efeito': 'dano',
              'elemento': 'fogo',
              'potencia': 'forte',
              'criatividade': 5,
              'narracao': 'Nunca deveria chegar.',
            }),
          );
          final fonte = FonteRemota(
            cliente: cliente,
            local: criarLocal(),
            log: log,
          );

          Veredito? resultado;
          fonte.julgarFeitico(_contextoFeitico).then((v) {
            resultado = v;
          });

          async.elapse(const Duration(seconds: 7));
          expect(resultado, isNull);

          async.elapse(const Duration(seconds: 2));
          expect(resultado, isNotNull);
          expect(resultado!.efeito, EfeitoFeitico.congelar);
          expect(resultado!.potencia, Potencia.fraca);

          expect(log.entradas, hasLength(1));
          expect(log.entradas.single.chamada, 'julgarFeitico');
          expect(log.entradas.single.origem, OrigemIa.local);
          expect(log.entradas.single.fallback, isTrue);
          expect(log.entradas.single.motivo, 'timeout');
        });
      },
    );

    test('cada tipo de falha produz motivo distinto no LogIa', () {
      fakeAsync((async) {
        final log = LogIa();
        final local = criarLocal();

        final clienteQuebrado = ClienteFalso(resposta: 'não é json');
        final clienteErroLlm = ClienteFalso(
          erro: const ErroLlm('HTTP 500', codigoHttp: 500),
        );
        final clienteInesperado = ClienteFalso(erro: ArgumentError('bug'));
        final clienteLento = ClienteFalso(atraso: const Duration(seconds: 9));

        final f1 = FonteRemota(
          cliente: clienteQuebrado,
          local: local,
          log: log,
        );
        final f2 = FonteRemota(cliente: clienteErroLlm, local: local, log: log);
        final f3 = FonteRemota(
          cliente: clienteInesperado,
          local: local,
          log: log,
        );
        final f4 = FonteRemota(cliente: clienteLento, local: local, log: log);

        var concluidos = 0;
        f1.julgarFeitico(_contextoFeitico).then((_) => concluidos++);
        f2.julgarFeitico(_contextoFeitico).then((_) => concluidos++);
        f3.julgarFeitico(_contextoFeitico).then((_) => concluidos++);
        f4.julgarFeitico(_contextoFeitico).then((_) => concluidos++);

        async.elapse(const Duration(seconds: 9));

        expect(concluidos, 4);
        expect(log.entradas, hasLength(4));
        expect(
          log.entradas.every((e) => e.fallback && e.origem == OrigemIa.local),
          isTrue,
        );
        final motivos = log.entradas.map((e) => e.motivo).toSet();
        expect(motivos, <String>{
          'json_invalido',
          'erro_llm',
          'erro_inesperado',
          'timeout',
        });
      });
    });
  });

  group('LogIa', () {
    test('retorna 0.0 para medianaMs e p95Ms quando vazio', () {
      final log = LogIa();
      expect(log.entradas, isEmpty);
      expect(log.medianaMs, 0.0);
      expect(log.p95Ms, 0.0);
    });

    test('calcula medianaMs corretamente para quantidade ímpar e par', () {
      final log = LogIa();
      for (final ms in const <int>[500, 100, 300]) {
        log.registrar(
          chamada: 'gerarAndar',
          ms: ms,
          origem: OrigemIa.remota,
          fallback: false,
        );
      }
      expect(log.medianaMs, 300.0);

      log.registrar(
        chamada: 'gerarAndar',
        ms: 400,
        origem: OrigemIa.remota,
        fallback: false,
      );
      expect(log.medianaMs, 350.0);
    });

    test('calcula p95Ms em amostras ordenadas e suporta limpar()', () {
      final log = LogIa();
      for (var i = 20; i >= 1; i--) {
        log.registrar(
          chamada: 'julgarFeitico',
          ms: i * 10,
          origem: OrigemIa.remota,
          fallback: false,
        );
      }
      // 20 valores de 10..200 -> ceil(20 * 0.95) = 19º elemento = 190.
      expect(log.p95Ms, 190.0);
      expect(log.medianaMs, 105.0);
      expect(
        () => log.entradas.add(
          const EntradaLogIa(
            chamada: 'x',
            ms: 1,
            origem: OrigemIa.local,
            fallback: true,
          ),
        ),
        throwsUnsupportedError,
      );

      log.limpar();
      expect(log.entradas, isEmpty);
      expect(log.medianaMs, 0.0);
      expect(log.p95Ms, 0.0);
    });

    test('EntradaLogIa implementa igualdade, hashCode e toJson', () {
      const a = EntradaLogIa(
        chamada: 'batizarItem',
        ms: 120,
        origem: OrigemIa.local,
        fallback: true,
        motivo: 'timeout',
      );
      const b = EntradaLogIa(
        chamada: 'batizarItem',
        ms: 120,
        origem: OrigemIa.local,
        fallback: true,
        motivo: 'timeout',
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a.toJson(), <String, dynamic>{
        'chamada': 'batizarItem',
        'ms': 120,
        'origem': 'local',
        'fallback': true,
        'motivo': 'timeout',
      });
    });
  });

  group('providers_ia', () {
    test('retorna FonteLocal quando ConfigIa não tem configuração', () {
      final container = ProviderContainer(
        overrides: [
          recursosProvider.overrideWithValue(const Recursos(iaRemota: true)),
          fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
          configIaProvider.overrideWithValue(
            const ConfigIa(baseUrl: '', apiKey: '', modelo: ''),
          ),
        ],
      );
      addTearDown(container.dispose);

      final fonte = container.read(fonteConteudoProvider);
      expect(fonte, isA<FonteLocal>());
    });

    test('retorna FonteRemota quando temConfig e volta para FonteLocal ao ativar forcarLocalProvider', () {
      final container = ProviderContainer(
        overrides: [
          recursosProvider.overrideWithValue(const Recursos(iaRemota: true)),
          fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
          configIaProvider.overrideWithValue(
            const ConfigIa(
              baseUrl: 'https://exemplo.invalido/v1',
              apiKey: 'chave-teste',
              modelo: 'modelo-teste',
            ),
          ),
          clienteLlmProvider.overrideWithValue(ClienteFalso()),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(fonteConteudoProvider), isA<FonteRemota>());

      container.read(forcarLocalProvider.notifier).definir(true);
      expect(container.read(forcarLocalProvider), isTrue);
      expect(container.read(fonteConteudoProvider), isA<FonteLocal>());

      container.read(forcarLocalProvider.notifier).alternar();
      expect(container.read(forcarLocalProvider), isFalse);
      expect(container.read(fonteConteudoProvider), isA<FonteRemota>());
    });
  });
}
