/// Erro lançado por implementações de [ClienteLlm] em falhas de rede, HTTP
/// ou resposta fora do formato esperado.
class ErroLlm implements Exception {
  const ErroLlm(this.mensagem, {this.codigoHttp});

  final String mensagem;
  final int? codigoHttp;

  @override
  String toString() {
    if (codigoHttp == null) return 'ErroLlm: $mensagem';
    return 'ErroLlm ($codigoHttp): $mensagem';
  }
}

/// Contrato único entre a camada de IA e o provedor de modelo.
abstract class ClienteLlm {
  /// Devolve o texto cru da resposta (JSON). Lança [ErroLlm] em erro de rede,
  /// HTTP ou resposta malformada.
  Future<String> gerarJson({
    required String sistema,
    required String prompt,
    required String nomeSchema,
    required Map<String, Object?> schema,
    required double temperatura,
  });
}
