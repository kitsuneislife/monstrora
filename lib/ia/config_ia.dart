/// Tempo limite de espera por chamada remota de IA (aplicado em `FonteRemota`).
const timeoutIa = Duration(seconds: 8);

/// Temperatura padrão para geração de conteúdo narrativo.
const tempConteudo = 0.9;

/// Temperatura mais baixa para julgamento estruturado de feitiços.
const tempFeitico = 0.6;

/// Habilita montagem livre das partes do monstro (plano B desliga).
const montagemLivre = true;

const _envBaseUrl = String.fromEnvironment('IA_BASE_URL');
const _envApiKey = String.fromEnvironment('IA_API_KEY');
const _envModelo = String.fromEnvironment('IA_MODELO');
const _envSuportaJsonSchema = bool.fromEnvironment(
  'IA_JSON_SCHEMA',
  defaultValue: true,
);

/// Configuração do adaptador de IA carregada via `--dart-define-from-file`.
class ConfigIa {
  const ConfigIa({
    required this.baseUrl,
    required this.apiKey,
    required this.modelo,
    this.suportaJsonSchema = true,
  });

  /// Instância ativa lida uma única vez a partir das variáveis de ambiente Dart.
  static const atual = ConfigIa(
    baseUrl: _envBaseUrl,
    apiKey: _envApiKey,
    modelo: _envModelo,
    suportaJsonSchema: _envSuportaJsonSchema,
  );

  final String baseUrl;
  final String apiKey;
  final String modelo;
  final bool suportaJsonSchema;

  /// Verdadeiro quando há URL base e modelo configurados para chamadas remotas.
  bool get temConfig => baseUrl.trim().isNotEmpty && modelo.trim().isNotEmpty;

  @override
  String toString() =>
      'ConfigIa(baseUrl: $baseUrl, modelo: $modelo, '
      'suportaJsonSchema: $suportaJsonSchema, temChave: ${apiKey.trim().isNotEmpty})';
}
