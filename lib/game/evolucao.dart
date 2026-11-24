import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/regras.dart';

/// Sufixos PT-BR aplicados ao nome da criatura ao evoluir, por elemento.
///
/// Só palavras de dois gêneros, para combinar com qualquer nome.
const Map<Elemento, List<String>> sufixosEvolucao = {
  Elemento.fogo: ['Ardente', 'Solar', 'Flamejante'],
  Elemento.gelo: ['Glacial', 'Polar', 'Invernal'],
  Elemento.raio: ['Trovejante', 'Fulgurante', 'Faiscante'],
  Elemento.terra: ['Colossal', 'Imponente', 'Ancestral'],
  Elemento.sombra: ['Abissal', 'Umbral', 'Crepuscular'],
  Elemento.luz: ['Radiante', 'Celestial', 'Brilhante'],
  Elemento.nenhum: ['Imortal', 'Sublime', 'Primordial'],
};

int _hashEstavel(String texto) {
  var hash = 0x811c9dc5;
  for (final unit in texto.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash;
}

/// Evolui [criatura] de forma determinística quando atinge [Regras.nivelEvolucao].
///
/// Adiciona sufixo elemental ao nome, substitui partes simples/ausentes por
/// variantes extras do Monster Builder Pack e marca `evoluida = true`.
Criatura evoluirCriatura(Criatura criatura) {
  if (criatura.evoluida || criatura.nivel < Regras.nivelEvolucao) {
    return criatura;
  }

  final hash = _hashEstavel(criatura.conteudo.nome);
  final aparencia = criatura.conteudo.aparencia;

  const chifresExtras = [
    ChifresMonstro.antennaLarge,
    ChifresMonstro.antennaSmall,
    ChifresMonstro.ear,
    ChifresMonstro.earRound,
    ChifresMonstro.hornLarge,
    ChifresMonstro.hornSmall,
  ];
  const bracosExtras = [
    BracosMonstro.b,
    BracosMonstro.c,
    BracosMonstro.d,
    BracosMonstro.e,
  ];
  const pernasExtras = [
    PernasMonstro.b,
    PernasMonstro.c,
    PernasMonstro.d,
    PernasMonstro.e,
  ];

  final novosChifres = aparencia.chifres == ChifresMonstro.nenhum
      ? chifresExtras[hash % chifresExtras.length]
      : aparencia.chifres;
  final novosBracos = aparencia.bracos == BracosMonstro.a
      ? bracosExtras[(hash >> 3) % bracosExtras.length]
      : aparencia.bracos;
  final novasPernas = aparencia.pernas == PernasMonstro.a
      ? pernasExtras[(hash >> 6) % pernasExtras.length]
      : aparencia.pernas;

  final opcoesSufixo =
      sufixosEvolucao[criatura.elemento] ?? sufixosEvolucao[Elemento.nenhum]!;
  final sufixo = opcoesSufixo[hash % opcoesSufixo.length];

  final novoConteudo = criatura.conteudo.copyWith(
    nome: '${criatura.conteudo.nome} $sufixo',
    aparencia: aparencia.copyWith(
      chifres: novosChifres,
      bracos: novosBracos,
      pernas: novasPernas,
    ),
  );

  return criatura.copyWith(conteudo: novoConteudo, evoluida: true);
}
