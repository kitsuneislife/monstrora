/// Tipos de status temporários aplicáveis em combate.
enum TipoStatus { queimando, atordoado, enfraquecido, escudo }

/// Instância imutável de um status ativo em um combatente.
class StatusAtivo {
  /// Cria um status ativo com [tipo], [valor] opcional e [turnosRestantes].
  const StatusAtivo({
    required this.tipo,
    this.valor = 0,
    required this.turnosRestantes,
  });

  /// Reconstrói [StatusAtivo] a partir de JSON.
  factory StatusAtivo.fromJson(Map<String, dynamic> json) {
    return StatusAtivo(
      tipo: TipoStatus.values.byName(json['tipo'] as String),
      valor: (json['valor'] as num?)?.toInt() ?? 0,
      turnosRestantes: (json['turnosRestantes'] as num).toInt(),
    );
  }

  /// Categoria do status ativo.
  final TipoStatus tipo;

  /// Intensidade numérica (dano por turno ou pontos de escudo).
  final int valor;

  /// Quantidade de turnos restantes até expirar.
  final int turnosRestantes;

  /// Retorna uma cópia com os campos informados alterados.
  StatusAtivo copyWith({TipoStatus? tipo, int? valor, int? turnosRestantes}) {
    return StatusAtivo(
      tipo: tipo ?? this.tipo,
      valor: valor ?? this.valor,
      turnosRestantes: turnosRestantes ?? this.turnosRestantes,
    );
  }

  /// Converte este status para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'tipo': tipo.name,
    'valor': valor,
    'turnosRestantes': turnosRestantes,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StatusAtivo &&
          runtimeType == other.runtimeType &&
          tipo == other.tipo &&
          valor == other.valor &&
          turnosRestantes == other.turnosRestantes;

  @override
  int get hashCode => Object.hash(tipo, valor, turnosRestantes);
}
