import 'dart:math';

const int _ladosD6 = 6;
const int _ladosD20 = 20;

/// Gerador de números pseudoaleatórios com semente e contador de avanços.
///
/// Todos os sorteios derivam de uma única chamada a [Random.nextDouble] por
/// operação para que `Rng(semente, avancos: n)` retome exatamente a mesma
/// sequência após qualquer mistura de métodos.
class Rng {
  /// Cria um gerador a partir de [semente], opcionalmente avançado [avancos]
  /// sorteios.
  Rng(this.semente, {int avancos = 0}) : _random = Random(semente) {
    if (avancos < 0) {
      throw ArgumentError.value(avancos, 'avancos', 'Não pode ser negativo.');
    }
    for (var i = 0; i < avancos; i++) {
      _proximoUnitario();
    }
  }

  /// Semente usada para inicializar o gerador.
  final int semente;

  final Random _random;
  int _avancos = 0;

  /// Quantidade de sorteios já realizados por esta instância.
  int get avancos => _avancos;

  /// Retorna o próximo valor em `[0.0, 1.0)` e registra o avanço.
  double _proximoUnitario() {
    _avancos++;
    return _random.nextDouble();
  }

  /// Sorteia um dado de 6 lados (`1` a `6`).
  int d6() => inteiro(1, _ladosD6);

  /// Sorteia um dado de 20 lados (`1` a `20`).
  int d20() => inteiro(1, _ladosD20);

  /// Sorteia um inteiro no intervalo inclusivo `[min, maxInclusivo]`.
  int inteiro(int min, int maxInclusivo) {
    if (min > maxInclusivo) {
      throw ArgumentError.value(
        maxInclusivo,
        'maxInclusivo',
        'Deve ser maior ou igual a min ($min).',
      );
    }
    final amplitude = maxInclusivo - min + 1;
    // Garante limite inclusivo mesmo se arredondamento em ponto flutuante
    // aproximar o produto de `amplitude`.
    final deslocamento = (_proximoUnitario() * amplitude).floor();
    return min + deslocamento.clamp(0, amplitude - 1);
  }

  /// Sorteia um ponto flutuante no intervalo `[0.0, 1.0)`.
  double fracao() => _proximoUnitario();

  /// Retorna `true` com probabilidade [p] em `[0.0, 1.0]`.
  bool chance(double p) {
    if (p.isNaN || p < 0.0 || p > 1.0) {
      throw ArgumentError.value(
        p,
        'p',
        'Probabilidade deve estar entre 0.0 e 1.0.',
      );
    }
    return _proximoUnitario() < p;
  }

  /// Escolhe um elemento uniformemente de [lista].
  T escolher<T>(List<T> lista) {
    if (lista.isEmpty) {
      throw ArgumentError.value(lista, 'lista', 'Não pode ser vazia.');
    }
    return lista[inteiro(0, lista.length - 1)];
  }

  /// Escolhe uma chave de [pesos] proporcionalmente ao seu peso inteiro.
  T ponderado<T>(Map<T, int> pesos) {
    if (pesos.isEmpty) {
      throw ArgumentError.value(pesos, 'pesos', 'Não pode ser vazio.');
    }
    var total = 0;
    for (final entrada in pesos.entries) {
      if (entrada.value < 0) {
        throw ArgumentError.value(
          entrada.value,
          'pesos',
          'Peso não pode ser negativo.',
        );
      }
      total += entrada.value;
    }
    if (total <= 0) {
      throw ArgumentError.value(
        pesos,
        'pesos',
        'Soma dos pesos deve ser maior que zero.',
      );
    }

    final alvo = inteiro(0, total - 1);
    var acumulado = 0;
    for (final entrada in pesos.entries) {
      acumulado += entrada.value;
      if (alvo < acumulado) {
        return entrada.key;
      }
    }
    throw StateError('Falha inesperada ao sortear peso.');
  }
}
