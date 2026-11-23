/// Origem da resposta entregue pela camada de conteúdo da IA.
enum OrigemIa { remota, local }

/// Registro imutável de telemetria de uma chamada à camada de IA.
///
/// Nunca armazena chaves de API nem prompts crus.
class EntradaLogIa {
  /// Cria uma entrada de log para [chamada] com duração [ms] e [origem].
  const EntradaLogIa({
    required this.chamada,
    required this.ms,
    required this.origem,
    required this.fallback,
    this.motivo,
  });

  /// Nome da operação executada (`gerarAndar`, `julgarFeitico`, etc.).
  final String chamada;

  /// Duração medida em milissegundos.
  final int ms;

  /// Origem efetiva do conteúdo devolvido (`remota` ou `local`).
  final OrigemIa origem;

  /// Verdadeiro quando a chamada precisou recorrer à `FonteLocal`.
  final bool fallback;

  /// Motivo curto do fallback (`timeout`, `erro_llm`, `json_invalido`, etc.).
  final String? motivo;

  /// Serializa a entrada para mapa JSON compatível com logs de telemetria.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'chamada': chamada,
    'ms': ms,
    'origem': origem.name,
    'fallback': fallback,
    'motivo': motivo,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EntradaLogIa &&
          runtimeType == other.runtimeType &&
          chamada == other.chamada &&
          ms == other.ms &&
          origem == other.origem &&
          fallback == other.fallback &&
          motivo == other.motivo;

  @override
  int get hashCode => Object.hash(chamada, ms, origem, fallback, motivo);

  @override
  String toString() =>
      'EntradaLogIa(chamada: $chamada, ms: $ms, origem: ${origem.name}, '
      'fallback: $fallback, motivo: $motivo)';
}

/// Histórico em memória de chamadas da camada de IA com estatísticas de latência.
class LogIa {
  final List<EntradaLogIa> _entradas = <EntradaLogIa>[];

  /// Visão imutável de todas as entradas registradas até o momento.
  List<EntradaLogIa> get entradas => List<EntradaLogIa>.unmodifiable(_entradas);

  /// Registra uma nova chamada no histórico em memória.
  void registrar({
    required String chamada,
    required int ms,
    required OrigemIa origem,
    required bool fallback,
    String? motivo,
  }) {
    _entradas.add(
      EntradaLogIa(
        chamada: chamada,
        ms: ms,
        origem: origem,
        fallback: fallback,
        motivo: motivo,
      ),
    );
  }

  /// Remove todas as entradas acumuladas.
  void limpar() {
    _entradas.clear();
  }

  /// Mediana das durações registradas em milissegundos (`0.0` quando vazio).
  double get medianaMs {
    if (_entradas.isEmpty) {
      return 0.0;
    }
    final valores = _msOrdenados();
    final meio = valores.length ~/ 2;
    if (valores.length.isOdd) {
      return valores[meio].toDouble();
    }
    return (valores[meio - 1] + valores[meio]) / 2.0;
  }

  /// Percentil 95 das durações registradas em milissegundos (`0.0` quando vazio).
  double get p95Ms {
    if (_entradas.isEmpty) {
      return 0.0;
    }
    final valores = _msOrdenados();
    final indice = ((valores.length * 0.95).ceil() - 1).clamp(
      0,
      valores.length - 1,
    );
    return valores[indice].toDouble();
  }

  List<int> _msOrdenados() => [for (final e in _entradas) e.ms]..sort();
}
