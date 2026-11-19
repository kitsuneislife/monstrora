import 'dart:convert';

import 'cliente_llm.dart';
import 'config_ia.dart';

/// Valores válidos para o campo `elemento` no spike de JSON estruturado.
const elementosSpike = <String>[
  'fogo',
  'gelo',
  'raio',
  'terra',
  'sombra',
  'luz',
  'nenhum',
];

/// Schema JSON do monstro simplificado pedido pelo spike da T0.04.
const schemaMonstroSpike = <String, Object?>{
  'type': 'object',
  'additionalProperties': false,
  'required': <String>['nome', 'descricao', 'elemento'],
  'properties': <String, Object?>{
    'nome': <String, Object?>{'type': 'string'},
    'descricao': <String, Object?>{'type': 'string'},
    'elemento': <String, Object?>{'type': 'string', 'enum': elementosSpike},
  },
};

/// Resultado retornado pelo spike de validação do adaptador de IA.
class ResultadoSpikeIa {
  const ResultadoSpikeIa({
    required this.jsonBruto,
    required this.dados,
    required this.elementoValido,
    required this.latencia,
  });

  final String jsonBruto;
  final Map<String, Object?> dados;
  final bool elementoValido;
  final Duration latencia;
}

/// Executa uma chamada simples ao [cliente] pedindo um monstro em JSON.
Future<ResultadoSpikeIa> executarSpikeIa(ClienteLlm cliente) async {
  final cronometro = Stopwatch()..start();
  final resposta = await cliente.gerarJson(
    sistema:
        'Você é o Mestre da Masmorra Viva, um RPG de fantasia com humor leve, '
        'em português do Brasil. Responda apenas no schema JSON fornecido.',
    prompt:
        'Crie um monstro simples de masmorra (nome curto, descrição curta e '
        'um elemento da lista permitida).',
    nomeSchema: 'monstro_spike',
    schema: schemaMonstroSpike,
    temperatura: tempConteudo,
  );
  cronometro.stop();

  final decoded = jsonDecode(resposta);
  if (decoded is! Map<String, Object?>) {
    throw const ErroLlm('Resposta do spike não é um objeto JSON.');
  }

  final elemento = decoded['elemento'];
  final elementoValido =
      elemento is String && elementosSpike.contains(elemento);

  return ResultadoSpikeIa(
    jsonBruto: resposta,
    dados: decoded,
    elementoValido: elementoValido,
    latencia: cronometro.elapsed,
  );
}
