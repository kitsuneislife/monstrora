import 'dart:convert';

import 'package:http/http.dart' as http;

import 'cliente_llm.dart';
import 'config_ia.dart';

/// Adaptador genérico para endpoints compatíveis com a API Chat Completions
/// da OpenAI (`POST {baseUrl}/chat/completions`).
class ClienteOpenAiCompat implements ClienteLlm {
  ClienteOpenAiCompat({required this.config, http.Client? client})
    : _client = client ?? http.Client();

  final ConfigIa config;
  final http.Client _client;

  @override
  Future<String> gerarJson({
    required String sistema,
    required String prompt,
    required String nomeSchema,
    required Map<String, Object?> schema,
    required double temperatura,
  }) async {
    if (!config.temConfig) {
      throw const ErroLlm('Configuração de IA ausente (baseUrl ou modelo).');
    }

    final base = config.baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/chat/completions');
    final chave = config.apiKey.trim();

    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (chave.isNotEmpty) 'Authorization': 'Bearer $chave',
    };

    final promptFinal = config.suportaJsonSchema
        ? prompt
        : '$prompt\n\nResponda exclusivamente com um objeto JSON que siga este schema ($nomeSchema):\n${jsonEncode(schema)}';

    final responseFormat = config.suportaJsonSchema
        ? <String, Object?>{
            'type': 'json_schema',
            'json_schema': <String, Object?>{
              'name': nomeSchema,
              'strict': true,
              'schema': schema,
            },
          }
        : <String, Object?>{'type': 'json_object'};

    final corpo = jsonEncode(<String, Object?>{
      'model': config.modelo.trim(),
      'messages': <Map<String, String>>[
        <String, String>{'role': 'system', 'content': sistema},
        <String, String>{'role': 'user', 'content': promptFinal},
      ],
      'temperature': temperatura,
      'response_format': responseFormat,
    });

    final http.Response resposta;
    try {
      resposta = await _client.post(uri, headers: headers, body: corpo);
    } on Exception catch (erro) {
      throw ErroLlm(_sanitizar('Falha de rede ao chamar LLM: $erro', chave));
    }

    if (resposta.statusCode != 200) {
      final detalhe = _extrairDetalheErro(resposta.body, chave);
      final sufixo = detalhe.isEmpty ? '' : ': $detalhe';
      throw ErroLlm(
        'Resposta HTTP ${resposta.statusCode} do provedor$sufixo',
        codigoHttp: resposta.statusCode,
      );
    }

    return _extrairConteudo(resposta.body, chave);
  }

  String _extrairConteudo(String body, String chave) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException catch (erro) {
      throw ErroLlm(
        _sanitizar(
          'JSON inválido na resposta do provedor: ${erro.message}',
          chave,
        ),
        codigoHttp: 200,
      );
    }

    if (decoded is! Map) {
      throw const ErroLlm(
        'Resposta do provedor não é um objeto JSON.',
        codigoHttp: 200,
      );
    }

    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) {
      throw const ErroLlm(
        'Resposta do provedor sem lista choices válida.',
        codigoHttp: 200,
      );
    }

    final primeira = choices.first;
    if (primeira is! Map) {
      throw const ErroLlm(
        'Primeiro item de choices inválido.',
        codigoHttp: 200,
      );
    }

    final message = primeira['message'];
    if (message is! Map) {
      throw const ErroLlm(
        'Resposta sem campo message válido em choices[0].',
        codigoHttp: 200,
      );
    }

    final content = message['content'];
    if (content is! String || content.trim().isEmpty) {
      throw const ErroLlm(
        'Conteúdo vazio ou inválido em choices[0].message.content.',
        codigoHttp: 200,
      );
    }

    return content;
  }

  String _extrairDetalheErro(String body, String chave) {
    final limpo = body.trim();
    if (limpo.isEmpty) return '';

    var detalhe = limpo;
    try {
      final decoded = jsonDecode(limpo);
      if (decoded is Map) {
        final erro = decoded['error'];
        if (erro is Map && erro['message'] is String) {
          detalhe = erro['message'] as String;
        } else if (decoded['message'] is String) {
          detalhe = decoded['message'] as String;
        }
      }
    } on FormatException {
      // Mantém texto bruto sanitizado quando o corpo de erro não for JSON.
    }

    final sanitizado = _sanitizar(detalhe.trim(), chave);
    if (sanitizado.length <= 200) return sanitizado;
    return '${sanitizado.substring(0, 200)}...';
  }

  String _sanitizar(String texto, String chave) {
    if (chave.isEmpty) return texto;
    return texto.replaceAll(chave, '[oculto]');
  }
}
