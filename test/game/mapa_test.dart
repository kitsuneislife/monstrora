import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';

void main() {
  const totalSementes = 1000;

  group('gerarMapa', () {
    test('é determinístico para a mesma semente', () {
      final mapaA = gerarMapa(Rng(42));
      final mapaB = gerarMapa(Rng(42));
      final mapaC = gerarMapa(Rng(99));

      expect(mapaA, equals(mapaB));
      expect(mapaA, isNot(equals(mapaC)));
    });

    test('mantém invariantes estruturais e conectividade em 1.000 sementes', () {
      for (var semente = 1; semente <= totalSementes; semente++) {
        final mapa = gerarMapa(Rng(semente));

        for (final sala in mapa.salas) {
          expect(
            sala.andar,
            inInclusiveRange(Regras.andarInicial, Regras.totalAndares),
          );
          expect(sala.coluna, inInclusiveRange(0, Regras.colunasMapa - 1));
        }

        // Andar 1: só combate e entre min/max salas.
        final andar1 = mapa.salasDoAndar(Regras.andarInicial);
        expect(
          andar1.length,
          inInclusiveRange(Regras.minSalasPorAndar, Regras.maxSalasPorAndar),
        );
        expect(andar1.every((s) => s.tipo == TipoSala.combate), isTrue);

        // Andares 1..7: quantidade válida, sem chefe e com saídas válidas.
        for (
          var andar = Regras.andarInicial;
          andar <= Regras.andarPreChefe;
          andar++
        ) {
          final doAndar = mapa.salasDoAndar(andar);
          expect(
            doAndar.length,
            inInclusiveRange(Regras.minSalasPorAndar, Regras.maxSalasPorAndar),
            reason: 'semente $semente andar $andar',
          );
          expect(doAndar.map((s) => s.coluna).toSet().length, doAndar.length);

          final ordenadas = List<Sala>.from(doAndar)
            ..sort((a, b) => a.coluna.compareTo(b.coluna));

          for (final sala in ordenadas) {
            expect(sala.tipo, isNot(TipoSala.chefe));
            expect(sala.ligacoes, isNotEmpty);
            for (final destinoCol in sala.ligacoes) {
              expect((destinoCol - sala.coluna).abs(), lessThanOrEqualTo(1));
              expect(mapa.salaEm(andar + 1, destinoCol), isNotNull);
            }
          }

          // Sem cruzamento de arestas entre salas adjacentes do mesmo andar.
          for (var i = 0; i < ordenadas.length - 1; i++) {
            final maxEsq = ordenadas[i].ligacoes.reduce(max);
            final minDir = ordenadas[i + 1].ligacoes.reduce(min);
            expect(
              maxEsq,
              lessThanOrEqualTo(minDir),
              reason: 'cruzamento na semente $semente andar $andar',
            );
          }
        }

        // Andar 7: ao menos uma fogueira.
        final andar7 = mapa.salasDoAndar(Regras.andarPreChefe);
        expect(
          andar7.any((s) => s.tipo == TipoSala.fogueira),
          isTrue,
          reason: 'semente $semente sem fogueira no andar 7',
        );

        // Andar 8: sala única do chefe na coluna do meio, sem saídas.
        final andar8 = mapa.salasDoAndar(Regras.andarChefe);
        expect(andar8.length, 1);
        final chefe = andar8.single;
        expect(chefe.tipo, TipoSala.chefe);
        expect(chefe.coluna, Regras.colunaChefe);
        expect(chefe.ligacoes, isEmpty);

        // Andares 2..8: toda sala possui ao menos uma entrada.
        for (
          var andar = Regras.andarInicial + 1;
          andar <= Regras.totalAndares;
          andar++
        ) {
          final anteriores = mapa.salasDoAndar(andar - 1);
          final doAndar = mapa.salasDoAndar(andar);
          for (final sala in doAndar) {
            final entradas = anteriores.where(
              (ant) => ant.ligacoes.contains(sala.coluna),
            );
            expect(
              entradas,
              isNotEmpty,
              reason:
                  'sala (${sala.andar}, ${sala.coluna}) sem entrada na semente $semente',
            );
          }
        }

        // Fogueiras consecutivas são evitadas sempre que possível.
        for (
          var andar = Regras.andarInicial + 1;
          andar < Regras.andarPreChefe;
          andar++
        ) {
          final anteriores = mapa.salasDoAndar(andar - 1);
          for (final sala in mapa.salasDoAndar(andar)) {
            if (sala.tipo == TipoSala.fogueira) {
              final vemDeFogueira = anteriores.any(
                (ant) =>
                    ant.tipo == TipoSala.fogueira &&
                    ant.ligacoes.contains(sala.coluna),
              );
              expect(vemDeFogueira, isFalse);
            }
          }
        }

        final andar6 = mapa.salasDoAndar(Regras.andarPreChefe - 1);
        for (final sala in andar7) {
          if (sala.tipo == TipoSala.fogueira) {
            final vemDeFogueira = andar6.any(
              (ant) =>
                  ant.tipo == TipoSala.fogueira &&
                  ant.ligacoes.contains(sala.coluna),
            );
            if (vemDeFogueira) {
              // Só ocorre se todas as salas do andar 7 tinham entrada de fogueira.
              final todasTinhamFogueira = andar7.every(
                (s7) => andar6.any(
                  (s6) =>
                      s6.tipo == TipoSala.fogueira &&
                      s6.ligacoes.contains(s7.coluna),
                ),
              );
              expect(todasTinhamFogueira, isTrue);
            }
          }
        }

        // Toda sala dos andares 1..7 alcança a sala do chefe.
        for (final inicio in mapa.salas) {
          if (inicio.andar == Regras.andarChefe) continue;
          expect(
            _alcancaChefe(mapa, inicio),
            isTrue,
            reason:
                'sala (${inicio.andar}, ${inicio.coluna}) não alcança chefe na semente $semente',
          );
        }
      }
    });

    test('respeita proporção global de tipos (±5 pp) nos andares 2..7', () {
      final contagens = <TipoSala, int>{
        TipoSala.combate: 0,
        TipoSala.elite: 0,
        TipoSala.evento: 0,
        TipoSala.bau: 0,
        TipoSala.fogueira: 0,
      };
      var totalSalas = 0;

      for (var semente = 1; semente <= totalSementes; semente++) {
        final mapa = gerarMapa(Rng(semente));
        for (
          var andar = Regras.andarInicial + 1;
          andar <= Regras.andarPreChefe;
          andar++
        ) {
          for (final sala in mapa.salasDoAndar(andar)) {
            expect(contagens.containsKey(sala.tipo), isTrue);
            contagens[sala.tipo] = contagens[sala.tipo]! + 1;
            totalSalas++;
          }
        }
      }

      final somaPesos =
          Regras.pesoSalaCombate +
          Regras.pesoSalaElite +
          Regras.pesoSalaEvento +
          Regras.pesoSalaBau +
          Regras.pesoSalaFogueira;

      final esperados = <TipoSala, double>{
        TipoSala.combate: Regras.pesoSalaCombate / somaPesos,
        TipoSala.evento: Regras.pesoSalaEvento / somaPesos,
        TipoSala.bau: Regras.pesoSalaBau / somaPesos,
        TipoSala.fogueira: Regras.pesoSalaFogueira / somaPesos,
      };

      for (final entrada in esperados.entries) {
        final observada = contagens[entrada.key]! / totalSalas;
        expect(
          (observada - entrada.value).abs(),
          lessThanOrEqualTo(0.05),
          reason:
              '${entrada.key.name}: observado ${(observada * 100).toStringAsFixed(2)}%, '
              'esperado ${(entrada.value * 100).toStringAsFixed(2)}%',
        );
      }
      expect(contagens[TipoSala.elite]!, greaterThan(0));
    });

    test(
      'salas de elite só aparecem nos andares 3..7 e no máximo 1 por andar',
      () {
        var totalElites = 0;
        for (var semente = 1; semente <= totalSementes; semente++) {
          final mapa = gerarMapa(Rng(semente));
          for (
            var andar = Regras.andarInicial;
            andar <= Regras.andarPreChefe;
            andar++
          ) {
            final elitesNoAndar = mapa
                .salasDoAndar(andar)
                .where((s) => s.tipo == TipoSala.elite)
                .length;
            if (andar < Regras.andarMinElite) {
              expect(
                elitesNoAndar,
                0,
                reason: 'elite no andar $andar (semente $semente)',
              );
            } else {
              expect(
                elitesNoAndar,
                lessThanOrEqualTo(1),
                reason: 'mais de 1 elite no andar $andar (semente $semente)',
              );
              totalElites += elitesNoAndar;
            }
          }
        }
        expect(totalElites, greaterThan(0));
      },
    );
  });

  group('salasAlcancaveis', () {
    test('retorna salas do andar 1 quando salaAtual é null', () {
      final mapa = gerarMapa(Rng(7));
      final iniciais = salasAlcancaveis(mapa, null);
      final esperadas = mapa.salasDoAndar(Regras.andarInicial)
        ..sort((a, b) => a.coluna.compareTo(b.coluna));

      expect(iniciais, equals(esperadas));
      expect(iniciais.every((s) => s.andar == Regras.andarInicial), isTrue);
    });

    test(
      'retorna apenas salas conectadas do andar seguinte e vazio no chefe',
      () {
        final mapa = gerarMapa(Rng(123));

        for (
          var andar = Regras.andarInicial;
          andar <= Regras.andarPreChefe;
          andar++
        ) {
          for (final sala in mapa.salasDoAndar(andar)) {
            final proximas = salasAlcancaveis(
              mapa,
              sala.copyWith(resolvida: true),
            );
            expect(
              proximas.map((s) => s.coluna).toList(),
              equals(sala.ligacoes),
            );
            expect(proximas.every((s) => s.andar == andar + 1), isTrue);
          }
        }

        final chefe = mapa.salasDoAndar(Regras.andarChefe).single;
        expect(salasAlcancaveis(mapa, chefe), isEmpty);
      },
    );
  });
}

bool _alcancaChefe(Mapa mapa, Sala inicio) {
  final visitadas = <(int, int)>{(inicio.andar, inicio.coluna)};
  final fila = <Sala>[inicio];

  while (fila.isNotEmpty) {
    final atual = fila.removeAt(0);
    if (atual.andar == Regras.andarChefe && atual.tipo == TipoSala.chefe) {
      return true;
    }
    for (final proxima in salasAlcancaveis(mapa, atual)) {
      final chave = (proxima.andar, proxima.coluna);
      if (visitadas.add(chave)) {
        fila.add(proxima);
      }
    }
  }
  return false;
}
