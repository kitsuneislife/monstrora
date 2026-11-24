import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/status.dart';
import 'package:masmorra_viva/game/regras.dart';

/// Anel elemental principal: fogo > gelo > terra > raio > fogo.
const List<Elemento> anelElemental = [
  Elemento.fogo,
  Elemento.gelo,
  Elemento.terra,
  Elemento.raio,
];

/// Golpe executável por uma criatura em combate.
class Golpe {
  /// Cria um golpe imutável com [nome], [elemento], [poder] e [recarga].
  const Golpe({
    required this.nome,
    required this.elemento,
    required this.poder,
    this.recarga = 0,
    this.status,
    this.chanceStatus = 0.0,
  });

  /// Nome exibido no botão de golpe em PT-BR (sentence case).
  final String nome;

  /// Elemento do golpe para cálculo de vantagem de tipo.
  final Elemento elemento;

  /// Poder base aplicado na fórmula `round(atq * poder / 10)`.
  final int poder;

  /// Turnos de recarga após usar este golpe (`0` significa sem recarga).
  final int recarga;

  /// Status opcional que o golpe pode aplicar ao alvo.
  final TipoStatus? status;

  /// Probabilidade (0.0 a 1.0) de aplicar [status].
  final double chanceStatus;

  /// Verdadeiro quando o golpe possui tempo de recarga.
  bool get ehForte => recarga > 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Golpe &&
          runtimeType == other.runtimeType &&
          nome == other.nome &&
          elemento == other.elemento &&
          poder == other.poder &&
          recarga == other.recarga &&
          status == other.status &&
          chanceStatus == other.chanceStatus;

  @override
  int get hashCode =>
      Object.hash(nome, elemento, poder, recarga, status, chanceStatus);
}

/// Retorna o elemento que possui vantagem contra [defensor].
Elemento fraquezaDe(Elemento defensor) {
  return switch (defensor) {
    Elemento.fogo => Elemento.raio,
    Elemento.gelo => Elemento.fogo,
    Elemento.terra => Elemento.gelo,
    Elemento.raio => Elemento.terra,
    Elemento.luz => Elemento.sombra,
    Elemento.sombra => Elemento.luz,
    Elemento.nenhum => Elemento.nenhum,
  };
}

/// Avança um passo no anel elemental (para trocas de fase do chefe).
Elemento proximoElementoNoAnel(Elemento atual) {
  final indice = anelElemental.indexOf(atual);
  if (indice >= 0) {
    return anelElemental[(indice + 1) % anelElemental.length];
  }
  return switch (atual) {
    Elemento.luz => Elemento.sombra,
    Elemento.sombra => Elemento.luz,
    _ => anelElemental.first,
  };
}

/// Calcula o multiplicador de tipo de [atacante] contra [defensor].
///
/// Anel: fogo > gelo > terra > raio > fogo (`Regras.multVantagem` / `Regras.multDesvantagem`).
/// Luz e sombra são fortes uma contra a outra (`Regras.multVantagem`).
/// `Elemento.nenhum` e demais pares são neutros (`Regras.multNeutro`).
double multiplicadorTipo(Elemento atacante, Elemento defensor) {
  if (atacante == Elemento.nenhum || defensor == Elemento.nenhum) {
    return Regras.multNeutro;
  }
  if (atacante == fraquezaDe(defensor)) {
    return Regras.multVantagem;
  }
  if (defensor == fraquezaDe(atacante)) {
    return Regras.multDesvantagem;
  }
  return Regras.multNeutro;
}

const Golpe _golpeNeutro = Golpe(
  nome: 'Investida',
  elemento: Elemento.nenhum,
  poder: Regras.poderGolpeNeutro,
);

/// Retorna os golpes disponíveis para uma criatura de [elemento] no [nivel].
///
/// Toda criatura tem 1 golpe neutro (poder 10) e 1 elemental (poder 12).
/// A partir de `Regras.nivelGolpeForte` (3), ganha o golpe forte (poder 18, recarga 3).
List<Golpe> golpesDe(Elemento elemento, int nivel) {
  final (elemental, forte) = switch (elemento) {
    Elemento.fogo => (
      const Golpe(
        nome: 'Brasa',
        elemento: Elemento.fogo,
        poder: Regras.poderGolpeElemental,
        status: TipoStatus.queimando,
        chanceStatus: Regras.chanceStatusElemental,
      ),
      const Golpe(
        nome: 'Labareda',
        elemento: Elemento.fogo,
        poder: Regras.poderGolpeForte,
        recarga: Regras.recargaGolpeForte,
        status: TipoStatus.queimando,
        chanceStatus: Regras.chanceStatusForte,
      ),
    ),
    Elemento.gelo => (
      const Golpe(
        nome: 'Geada',
        elemento: Elemento.gelo,
        poder: Regras.poderGolpeElemental,
        status: TipoStatus.atordoado,
        chanceStatus: Regras.chanceStatusAtordoarElemental,
      ),
      const Golpe(
        nome: 'Avalanche',
        elemento: Elemento.gelo,
        poder: Regras.poderGolpeForte,
        recarga: Regras.recargaGolpeForte,
        status: TipoStatus.atordoado,
        chanceStatus: Regras.chanceStatusAtordoarForte,
      ),
    ),
    Elemento.terra => (
      const Golpe(
        nome: 'Pedrada',
        elemento: Elemento.terra,
        poder: Regras.poderGolpeElemental,
        status: TipoStatus.enfraquecido,
        chanceStatus: Regras.chanceStatusElemental,
      ),
      const Golpe(
        nome: 'Tremor',
        elemento: Elemento.terra,
        poder: Regras.poderGolpeForte,
        recarga: Regras.recargaGolpeForte,
        status: TipoStatus.enfraquecido,
        chanceStatus: Regras.chanceStatusForte,
      ),
    ),
    Elemento.raio => (
      const Golpe(
        nome: 'Centelha',
        elemento: Elemento.raio,
        poder: Regras.poderGolpeElemental,
        status: TipoStatus.atordoado,
        chanceStatus: Regras.chanceStatusAtordoarElemental,
      ),
      const Golpe(
        nome: 'Trovoada',
        elemento: Elemento.raio,
        poder: Regras.poderGolpeForte,
        recarga: Regras.recargaGolpeForte,
        status: TipoStatus.atordoado,
        chanceStatus: Regras.chanceStatusAtordoarForte,
      ),
    ),
    Elemento.luz => (
      const Golpe(
        nome: 'Clarão',
        elemento: Elemento.luz,
        poder: Regras.poderGolpeElemental,
        status: TipoStatus.enfraquecido,
        chanceStatus: Regras.chanceStatusElemental,
      ),
      const Golpe(
        nome: 'Raio solar',
        elemento: Elemento.luz,
        poder: Regras.poderGolpeForte,
        recarga: Regras.recargaGolpeForte,
        status: TipoStatus.enfraquecido,
        chanceStatus: Regras.chanceStatusForte,
      ),
    ),
    Elemento.sombra => (
      const Golpe(
        nome: 'Garra sombria',
        elemento: Elemento.sombra,
        poder: Regras.poderGolpeElemental,
        status: TipoStatus.enfraquecido,
        chanceStatus: Regras.chanceStatusElemental,
      ),
      const Golpe(
        nome: 'Eclipse',
        elemento: Elemento.sombra,
        poder: Regras.poderGolpeForte,
        recarga: Regras.recargaGolpeForte,
        status: TipoStatus.enfraquecido,
        chanceStatus: Regras.chanceStatusForte,
      ),
    ),
    Elemento.nenhum => (
      const Golpe(
        nome: 'Golpe firme',
        elemento: Elemento.nenhum,
        poder: Regras.poderGolpeElemental,
      ),
      const Golpe(
        nome: 'Impacto brutal',
        elemento: Elemento.nenhum,
        poder: Regras.poderGolpeForte,
        recarga: Regras.recargaGolpeForte,
      ),
    ),
  };

  return List<Golpe>.unmodifiable([
    _golpeNeutro,
    elemental,
    if (nivel >= Regras.nivelGolpeForte) forte,
  ]);
}
