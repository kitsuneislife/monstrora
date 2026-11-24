import 'dart:math';

import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';

/// Gera o mapa completo da masmorra para uma partida a partir de [rng].
///
/// Produz uma grade de [Regras.totalAndares] andares por [Regras.colunasMapa]
/// colunas: os andares de [Regras.andarInicial] a [Regras.andarPreChefe] têm
/// entre [Regras.minSalasPorAndar] e [Regras.maxSalasPorAndar] salas, e o andar
/// [Regras.andarChefe] tem apenas a sala do chefe em [Regras.colunaChefe]. As
/// ligações só alcançam colunas iguais ou adjacentes no andar seguinte, sem
/// cruzamento, garantindo saída até o chefe e entrada em todo nó a partir do
/// segundo andar.
Mapa gerarMapa(Rng rng) {
  final colunasPorAndar = <int, List<int>>{};
  for (
    var andar = Regras.andarInicial;
    andar <= Regras.andarPreChefe;
    andar++
  ) {
    colunasPorAndar[andar] = _sortearColunasAndar(rng);
  }
  colunasPorAndar[Regras.andarChefe] = const [Regras.colunaChefe];

  final ligacoesPorAndar = <int, Map<int, List<int>>>{};
  for (
    var andar = Regras.andarInicial;
    andar <= Regras.andarPreChefe;
    andar++
  ) {
    ligacoesPorAndar[andar] = _sortearLigacoes(
      colunasPorAndar[andar]!,
      colunasPorAndar[andar + 1]!,
      rng,
    );
  }

  final salas = <Sala>[];
  final salasPorAndar = <int, List<Sala>>{};

  for (
    var andar = Regras.andarInicial;
    andar <= Regras.andarPreChefe;
    andar++
  ) {
    final colunas = colunasPorAndar[andar]!;
    final ligacoes = ligacoesPorAndar[andar]!;
    final salasAnterior = salasPorAndar[andar - 1] ?? const <Sala>[];

    final doAndar = <Sala>[];
    var temEliteNoAndar = false;
    for (final coluna in colunas) {
      final tipo = andar == Regras.andarInicial
          ? TipoSala.combate
          : _sortearTipoSala(
              rng,
              evitarFogueira: _temFogueiraAnterior(salasAnterior, coluna),
              permitirElite: andar >= Regras.andarMinElite && !temEliteNoAndar,
            );
      if (tipo == TipoSala.elite) {
        temEliteNoAndar = true;
      }
      doAndar.add(
        Sala(
          andar: andar,
          coluna: coluna,
          tipo: tipo,
          ligacoes: ligacoes[coluna]!,
        ),
      );
    }

    if (andar == Regras.andarPreChefe) {
      _garantirFogueiraAndarPreChefe(doAndar, salasAnterior, rng);
    }

    salasPorAndar[andar] = doAndar;
    salas.addAll(doAndar);
  }

  salas.add(
    const Sala(
      andar: Regras.andarChefe,
      coluna: Regras.colunaChefe,
      tipo: TipoSala.chefe,
    ),
  );

  return Mapa(salas: List<Sala>.unmodifiable(salas));
}

/// Retorna as salas acessíveis a partir de [salaAtual] no [mapa].
///
/// Quando [salaAtual] é `null`, retorna as salas do andar inicial ordenadas
/// por coluna. Caso contrário, retorna as salas do andar seguinte indicadas em
/// `salaAtual.ligacoes`.
List<Sala> salasAlcancaveis(Mapa mapa, Sala? salaAtual) {
  if (salaAtual == null) {
    final iniciais = mapa.salasDoAndar(Regras.andarInicial);
    iniciais.sort((a, b) => a.coluna.compareTo(b.coluna));
    return List<Sala>.unmodifiable(iniciais);
  }

  final proximoAndar = salaAtual.andar + 1;
  final alcancaveis = <Sala>[];
  for (final coluna in salaAtual.ligacoes) {
    final sala = mapa.salaEm(proximoAndar, coluna);
    if (sala != null) {
      alcancaveis.add(sala);
    }
  }
  alcancaveis.sort((a, b) => a.coluna.compareTo(b.coluna));
  return List<Sala>.unmodifiable(alcancaveis);
}

List<int> _sortearColunasAndar(Rng rng) {
  final quantidade = rng.inteiro(
    Regras.minSalasPorAndar,
    Regras.maxSalasPorAndar,
  );
  final colunas = List<int>.generate(Regras.colunasMapa, (i) => i);
  while (colunas.length > quantidade) {
    colunas.removeAt(rng.inteiro(0, colunas.length - 1));
  }
  return colunas;
}

Map<int, List<int>> _sortearLigacoes(
  List<int> origem,
  List<int> destino,
  Rng rng,
) {
  final combinacoes = _gerarCombinacoesLigacoes(
    origem,
    destino,
    limitarSaidas: true,
  );
  final escolhida = combinacoes.isNotEmpty
      ? rng.escolher(combinacoes)
      : rng.escolher(
          _gerarCombinacoesLigacoes(origem, destino, limitarSaidas: false),
        );

  return {
    for (var i = 0; i < origem.length; i++)
      origem[i]: List<int>.unmodifiable(escolhida[i]),
  };
}

/// Enumera partições monótonas de [destino] entre [origem] para impedir
/// cruzamento de arestas e garantir cobertura total de origem e destino.
List<List<List<int>>> _gerarCombinacoesLigacoes(
  List<int> origem,
  List<int> destino, {
  required bool limitarSaidas,
}) {
  final m = origem.length;
  final n = destino.length;
  final lo = List<int>.filled(m, 0);
  final hi = List<int>.filled(m, -1);

  for (var i = 0; i < m; i++) {
    var primeiro = n;
    var ultimo = -1;
    for (var j = 0; j < n; j++) {
      if ((origem[i] - destino[j]).abs() <= 1) {
        if (j < primeiro) primeiro = j;
        if (j > ultimo) ultimo = j;
      }
    }
    if (primeiro > ultimo) {
      return const [];
    }
    lo[i] = primeiro;
    hi[i] = ultimo;
  }

  if (lo[0] > 0 || hi[m - 1] < n - 1) {
    return const [];
  }

  final resultado = <List<List<int>>>[];
  final atual = <List<int>>[];

  void buscar(int idx, int minL, int maxL) {
    if (idx == m) {
      resultado.add(List<List<int>>.from(atual));
      return;
    }

    final inicioL = idx == 0 ? 0 : max(lo[idx], minL);
    final fimL = idx == 0 ? 0 : min(hi[idx], maxL);
    for (var l = inicioL; l <= fimL; l++) {
      final limiteR = limitarSaidas ? min(hi[idx], l + 1) : hi[idx];
      final minR = idx == m - 1 ? n - 1 : l;
      if (minR > limiteR) continue;

      for (var r = minR; r <= limiteR; r++) {
        atual.add([for (var j = l; j <= r; j++) destino[j]]);
        buscar(idx + 1, r, r + 1);
        atual.removeLast();
      }
    }
  }

  buscar(0, 0, 0);
  return resultado;
}

bool _temFogueiraAnterior(List<Sala> salasAnterior, int coluna) {
  for (final sala in salasAnterior) {
    if (sala.tipo == TipoSala.fogueira && sala.ligacoes.contains(coluna)) {
      return true;
    }
  }
  return false;
}

TipoSala _sortearTipoSala(
  Rng rng, {
  required bool evitarFogueira,
  bool permitirElite = false,
}) {
  return rng.ponderado({
    TipoSala.combate: Regras.pesoSalaCombate,
    if (permitirElite) TipoSala.elite: Regras.pesoSalaElite,
    TipoSala.evento: Regras.pesoSalaEvento,
    TipoSala.bau: Regras.pesoSalaBau,
    if (!evitarFogueira) TipoSala.fogueira: Regras.pesoSalaFogueira,
  });
}

void _garantirFogueiraAndarPreChefe(
  List<Sala> salasPreChefe,
  List<Sala> salasAnterior,
  Rng rng,
) {
  if (salasPreChefe.any((s) => s.tipo == TipoSala.fogueira)) {
    return;
  }

  // Prefere converter uma sala sem fogueira na entrada para evitar sequência.
  final indicesElegiveis = <int>[
    for (var i = 0; i < salasPreChefe.length; i++)
      if (!_temFogueiraAnterior(salasAnterior, salasPreChefe[i].coluna)) i,
  ];
  final pool = indicesElegiveis.isNotEmpty
      ? indicesElegiveis
      : List<int>.generate(salasPreChefe.length, (i) => i);
  final escolhido = rng.escolher(pool);
  salasPreChefe[escolhido] = salasPreChefe[escolhido].copyWith(
    tipo: TipoSala.fogueira,
  );
}
