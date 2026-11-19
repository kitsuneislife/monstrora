import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:masmorra_viva/ia/cliente_llm.dart';
import 'package:masmorra_viva/ia/cliente_openai_compat.dart';
import 'package:masmorra_viva/ia/config_ia.dart';

void main() {
  const schemaExemplo = <String, Object?>{
    'type': 'object',
    'additionalProperties': false,
    'required': <String>['nome', 'elemento'],
    'properties': <String, Object?>{
      'nome': <String, Object?>{'type': 'string'},
      'elemento': <String, Object?>{
        'type': 'string',
        'enum': <String>['fogo', 'gelo'],
      },
    },
  };

  test(
    'envia json_schema estrito e devolve choices[0].message.content',
    () async {
      late http.Request capturado;
      final mock = MockClient((request) async {
        capturado = request;
        return http.Response(
          jsonEncode(<String, Object?>{
            'choices': <Object?>[
              <String, Object?>{
                'message': <String, Object?>{
                  'content': '{"nome":"Gosma","elemento":"fogo"}',
                },
              },
            ],
          }),
          200,
        );
      });

      final cliente = ClienteOpenAiCompat(
        config: const ConfigIa(
          baseUrl: 'https://api.exemplo.com/v1',
          apiKey: 'segredo-123',
          modelo: 'modelo-flash',
          suportaJsonSchema: true,
        ),
        client: mock,
      );

      final resultado = await cliente.gerarJson(
        sistema: 'Sistema RPG',
        prompt: 'Gere um monstro',
        nomeSchema: 'monstro_spike',
        schema: schemaExemplo,
        temperatura: 0.9,
      );

      expect(resultado, '{"nome":"Gosma","elemento":"fogo"}');
      expect(capturado.method, 'POST');
      expect(
        capturado.url.toString(),
        'https://api.exemplo.com/v1/chat/completions',
      );
      expect(capturado.headers['Content-Type'], startsWith('application/json'));
      expect(capturado.headers['Authorization'], 'Bearer segredo-123');

      final body = jsonDecode(capturado.body) as Map<String, Object?>;
      expect(body['model'], 'modelo-flash');
      expect(body['temperature'], 0.9);
      expect(body['messages'], <Object?>[
        <String, Object?>{'role': 'system', 'content': 'Sistema RPG'},
        <String, Object?>{'role': 'user', 'content': 'Gere um monstro'},
      ]);
      expect(body['response_format'], <String, Object?>{
        'type': 'json_schema',
        'json_schema': <String, Object?>{
          'name': 'monstro_spike',
          'strict': true,
          'schema': schemaExemplo,
        },
      });
    },
  );

  test('usa json_object e inclui schema no prompt quando suportaJsonSchema é falso', () async {
    late Map<String, Object?> body;
    final mock = MockClient((request) async {
      body = jsonDecode(request.body) as Map<String, Object?>;
      return http.Response(
        jsonEncode(<String, Object?>{
          'choices': <Object?>[
            <String, Object?>{
              'message': <String, Object?>{
                'content': '{"nome":"Cubo","elemento":"gelo"}',
              },
            },
          ],
        }),
        200,
      );
    });

    final cliente = ClienteOpenAiCompat(
      config: const ConfigIa(
        baseUrl: 'https://api.exemplo.com/v1',
        apiKey: 'segredo-123',
        modelo: 'modelo-local',
        suportaJsonSchema: false,
      ),
      client: mock,
    );

    final resultado = await cliente.gerarJson(
      sistema: 'Sistema RPG',
      prompt: 'Gere um monstro',
      nomeSchema: 'monstro_spike',
      schema: schemaExemplo,
      temperatura: 0.6,
    );

    expect(resultado, '{"nome":"Cubo","elemento":"gelo"}');
    expect(body['response_format'], <String, Object?>{'type': 'json_object'});
    final messages = body['messages'] as List<Object?>;
    final userMessage = messages[1] as Map<String, Object?>;
    expect(userMessage['role'], 'user');
    expect(userMessage['content'] as String, contains('monstro_spike'));
    expect(
      userMessage['content'] as String,
      contains(jsonEncode(schemaExemplo)),
    );
  });

  test('normaliza baseUrl com ou sem barra final', () async {
    final urls = <String>[];
    final mock = MockClient((request) async {
      urls.add(request.url.toString());
      return http.Response(
        jsonEncode(<String, Object?>{
          'choices': <Object?>[
            <String, Object?>{
              'message': <String, Object?>{'content': '{}'},
            },
          ],
        }),
        200,
      );
    });

    for (final baseUrl in <String>[
      'http://localhost:1234/v1',
      'http://localhost:1234/v1/',
      'http://localhost:1234/v1///',
    ]) {
      final cliente = ClienteOpenAiCompat(
        config: ConfigIa(baseUrl: baseUrl, apiKey: '', modelo: 'local'),
        client: mock,
      );
      await cliente.gerarJson(
        sistema: 's',
        prompt: 'p',
        nomeSchema: 'x',
        schema: schemaExemplo,
        temperatura: 0.5,
      );
    }

    expect(urls, everyElement('http://localhost:1234/v1/chat/completions'));
  });

  test('não envia header Authorization quando apiKey está vazia', () async {
    late Map<String, String> headers;
    final mock = MockClient((request) async {
      headers = request.headers;
      return http.Response(
        jsonEncode(<String, Object?>{
          'choices': <Object?>[
            <String, Object?>{
              'message': <String, Object?>{'content': '{}'},
            },
          ],
        }),
        200,
      );
    });

    final cliente = ClienteOpenAiCompat(
      config: const ConfigIa(
        baseUrl: 'http://localhost:11434/v1',
        apiKey: '   ',
        modelo: 'llama',
      ),
      client: mock,
    );

    await cliente.gerarJson(
      sistema: 's',
      prompt: 'p',
      nomeSchema: 'x',
      schema: schemaExemplo,
      temperatura: 0.9,
    );

    expect(
      headers.keys.map((k) => k.toLowerCase()),
      isNot(contains('authorization')),
    );
  });

  test('lança ErroLlm em HTTP 401 e 500 sem vazar a chave', () async {
    const chaveSecreta = 'sk-chave-super-secreta-999';

    for (final status in <int>[401, 500]) {
      final mock = MockClient(
        (_) async => http.Response(
          jsonEncode(<String, Object?>{
            'error': <String, Object?>{
              'message': 'Chave inválida: $chaveSecreta no cabeçalho',
            },
          }),
          status,
        ),
      );

      final cliente = ClienteOpenAiCompat(
        config: const ConfigIa(
          baseUrl: 'https://api.exemplo.com/v1',
          apiKey: chaveSecreta,
          modelo: 'modelo-flash',
        ),
        client: mock,
      );

      await expectLater(
        cliente.gerarJson(
          sistema: 's',
          prompt: 'p',
          nomeSchema: 'x',
          schema: schemaExemplo,
          temperatura: 0.9,
        ),
        throwsA(
          isA<ErroLlm>()
              .having((e) => e.codigoHttp, 'codigoHttp', status)
              .having(
                (e) => e.mensagem,
                'mensagem',
                isNot(contains(chaveSecreta)),
              )
              .having(
                (e) => e.toString(),
                'toString',
                isNot(contains(chaveSecreta)),
              ),
        ),
      );
    }
  });

  test(
    'lança ErroLlm quando resposta 200 vem sem choices válido ou JSON inválido',
    () async {
      final respostasInvalidas = <String>[
        'nao-e-json',
        '[]',
        jsonEncode(<String, Object?>{}),
        jsonEncode(<String, Object?>{'choices': <Object?>[]}),
        jsonEncode(<String, Object?>{
          'choices': <Object?>[
            <String, Object?>{'message': <String, Object?>{}},
          ],
        }),
        jsonEncode(<String, Object?>{
          'choices': <Object?>[
            <String, Object?>{
              'message': <String, Object?>{'content': '   '},
            },
          ],
        }),
      ];

      for (final corpo in respostasInvalidas) {
        final mock = MockClient((_) async => http.Response(corpo, 200));
        final cliente = ClienteOpenAiCompat(
          config: const ConfigIa(
            baseUrl: 'https://api.exemplo.com/v1',
            apiKey: 'sk-teste',
            modelo: 'modelo',
          ),
          client: mock,
        );

        await expectLater(
          cliente.gerarJson(
            sistema: 's',
            prompt: 'p',
            nomeSchema: 'x',
            schema: schemaExemplo,
            temperatura: 0.9,
          ),
          throwsA(isA<ErroLlm>()),
        );
      }
    },
  );

  test('lança ErroLlm em falha de rede sem vazar a chave', () async {
    const chaveSecreta = 'sk-chave-rede-123';
    final mock = MockClient(
      (request) async => throw http.ClientException(
        'Falha com token $chaveSecreta',
        request.url,
      ),
    );

    final cliente = ClienteOpenAiCompat(
      config: const ConfigIa(
        baseUrl: 'https://api.exemplo.com/v1',
        apiKey: chaveSecreta,
        modelo: 'modelo',
      ),
      client: mock,
    );

    await expectLater(
      cliente.gerarJson(
        sistema: 's',
        prompt: 'p',
        nomeSchema: 'x',
        schema: schemaExemplo,
        temperatura: 0.9,
      ),
      throwsA(
        isA<ErroLlm>()
            .having(
              (e) => e.mensagem,
              'mensagem',
              isNot(contains(chaveSecreta)),
            )
            .having(
              (e) => e.toString(),
              'toString',
              isNot(contains(chaveSecreta)),
            ),
      ),
    );
  });

  test(
    'ConfigIa.temConfig exige baseUrl e modelo, mas permite apiKey vazia',
    () {
      const semUrl = ConfigIa(baseUrl: '', apiKey: 'k', modelo: 'm');
      const semModelo = ConfigIa(baseUrl: 'http://x', apiKey: 'k', modelo: ' ');
      const validaSemChave = ConfigIa(
        baseUrl: 'http://localhost:1234/v1',
        apiKey: '',
        modelo: 'local',
      );

      expect(semUrl.temConfig, isFalse);
      expect(semModelo.temConfig, isFalse);
      expect(validaSemChave.temConfig, isTrue);
      expect(validaSemChave.toString(), isNot(contains('apiKey: ')));
    },
  );
}
