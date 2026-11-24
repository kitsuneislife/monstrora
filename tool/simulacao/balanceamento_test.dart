// Simulador de balanceamento: joga muitas partidas com um bot simples sobre a
// FonteLocal e imprime taxa de vitória, andar alcançado e quantas partidas um
// jogador leva até vencer o chefe, comprando melhorias na Taverna entre elas.
//
// Não roda no `tool/check.sh`. Uso:
//   flutter test tool/simulacao/balanceamento_test.dart
// Variáveis: SIM_JOGADORES (padrão 200), SIM_PARTIDAS (padrão 25).
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/game/taverna.dart' as taverna;
import 'package:masmorra_viva/ia/config_ia.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';

class _Partida {
  _Partida(this.andar, this.vitoria, this.turnos, this.ouro);
  final int andar;
  final bool vitoria;
  final int turnos;
  final int ouro;
}

Future<_Partida> _jogar(ProviderContainer c, int semente) async {
  final ctl = c.read(partidaProvider.notifier);
  ctl.novaPartida(semente);
  final rng = Rng(semente * 7919 + 1);
  var turnos = 0;

  while (true) {
    final p = c.read(partidaProvider)!;
    if (p.terminada) break;
    final alcancaveis = salasAlcancaveis(p.mapa, p.salaAtual);
    if (alcancaveis.isEmpty) break;

    final ferido = p.heroi.pv < p.heroi.pvMax * 0.6;
    final destino = alcancaveis.firstWhere(
      (s) => ferido && s.tipo == TipoSala.fogueira,
      orElse: () => alcancaveis[rng.inteiro(0, alcancaveis.length - 1)],
    );
    await ctl.entrarSalaComConteudo(destino);
    final sala = c.read(partidaProvider)!.salaAtual!;

    switch (sala.tipo) {
      case TipoSala.combate || TipoSala.chefe:
        while (ctl.combateAtual!.resultado == ResultadoCombate.emAndamento &&
            turnos < 100000) {
          final h = ctl.combateAtual!.heroi;
          if (h.pv <= h.pvMax * 0.4 && h.pocoes > 0) {
            ctl.usarPocao();
          } else {
            ctl.atacar();
          }
          turnos++;
        }
        final res = ctl.combateAtual!.resultado;
        if (res == ResultadoCombate.derrota) {
          ctl.terminar(vitoria: false);
          return _fim(c, sala.andar, false, turnos);
        }
        if (sala.tipo == TipoSala.chefe) {
          ctl.terminar();
          return _fim(c, sala.andar, true, turnos);
        }
        final loot = ctl.ultimoLootCombate;
        if (loot != null) {
          _equiparSeMelhor(c, await ctl.abrirBau(itemSorteado: loot));
        }
        ctl.resolverSala();
      case TipoSala.bau:
        _equiparSeMelhor(c, await ctl.abrirBau());
        ctl.resolverSala();
      case TipoSala.fogueira:
        ctl.descansar();
        ctl.resolverSala();
      case TipoSala.evento:
        final n = sala.evento!.opcoes.length;
        ctl.escolherOpcao(rng.inteiro(0, n - 1));
        final depois = c.read(partidaProvider)!;
        if (depois.heroi.pv <= 0 || depois.terminada) {
          ctl.terminar(vitoria: false);
          return _fim(c, sala.andar, false, turnos);
        }
        ctl.resolverSala();
    }
  }
  final p = c.read(partidaProvider)!;
  return _fim(c, p.salaAtual?.andar ?? 1, false, turnos);
}

_Partida _fim(ProviderContainer c, int andar, bool vitoria, int turnos) {
  return _Partida(andar, vitoria, turnos, c.read(metaProvider).ouro);
}

void _equiparSeMelhor(ProviderContainer c, Item item) {
  final eq = c.read(partidaProvider)!.heroi.equipamento;
  final atual = switch (item.slot) {
    Slot.arma => eq.arma,
    Slot.armadura => eq.armadura,
    Slot.amuleto => eq.amuleto,
  };
  if (atual == null || item.bonus > atual.bonus) {
    c.read(partidaProvider.notifier).equipar(item);
  }
}

void _gastarOuro(ProviderContainer c) {
  // Compra sempre a melhoria mais barata disponível, como um jogador novo.
  while (true) {
    final meta = c.read(metaProvider);
    Melhoria? melhor;
    int? menor;
    for (final m in Melhoria.values) {
      final custo = taverna.custoProximo(meta, m);
      if (custo != null &&
          custo <= meta.ouro &&
          (menor == null || custo < menor)) {
        melhor = m;
        menor = custo;
      }
    }
    if (melhor == null) return;
    c.read(metaProvider.notifier).comprarMelhoria(melhor);
  }
}

String _histograma(List<int> andares) {
  final h = <int, int>{};
  for (final a in andares) {
    h[a] = (h[a] ?? 0) + 1;
  }
  final chaves = h.keys.toList()..sort();
  return chaves.map((k) => '$k:${h[k]}').join(' ');
}

void main() {
  final jogadores =
      int.tryParse(Platform.environment['SIM_JOGADORES'] ?? '') ?? 200;
  final partidasPorJogador =
      int.tryParse(Platform.environment['SIM_PARTIDAS'] ?? '') ?? 25;
  final fallback = File('assets/fallback.json').readAsStringSync();

  test('simula $jogadores jogadores x $partidasPorJogador partidas', () async {
    final ateVencer = <int>[];
    final andarPorPartida = List.generate(partidasPorJogador, (_) => <int>[]);
    final vitoriasPorPartida = List.filled(partidasPorJogador, 0);
    final turnosPorPartida = List.generate(partidasPorJogador, (_) => <int>[]);

    for (var j = 0; j < jogadores; j++) {
      final c = ProviderContainer(
        overrides: [
          fallbackJsonInicialProvider.overrideWithValue(fallback),
          configIaProvider.overrideWithValue(
            const ConfigIa(baseUrl: '', apiKey: '', modelo: ''),
          ),
          fonteLocalProvider.overrideWithValue(FonteLocal(fallback, Rng(j))),
        ],
      );
      c.read(metaProvider.notifier).definirMeta(const Meta());
      int? primeira;
      for (var k = 0; k < partidasPorJogador; k++) {
        final r = await _jogar(c, j * 1000 + k);
        andarPorPartida[k].add(r.andar);
        turnosPorPartida[k].add(r.turnos);
        if (r.vitoria) {
          vitoriasPorPartida[k]++;
          primeira ??= k + 1;
        }
        _gastarOuro(c);
      }
      ateVencer.add(primeira ?? 999);
      c.dispose();
    }

    double media(List<int> l) =>
        l.isEmpty ? 0 : l.reduce((a, b) => a + b) / l.length;
    final buf = StringBuffer()
      ..writeln(
        'Jogadores: $jogadores · partidas por jogador: $partidasPorJogador',
      )
      ..writeln('| Partida | Vitórias | Andar médio | Turnos médios |')
      ..writeln('|---|---|---|---|');
    for (var k = 0; k < partidasPorJogador; k++) {
      final pct = (100 * vitoriasPorPartida[k] / jogadores).toStringAsFixed(0);
      buf.writeln(
        '| ${k + 1} | $pct% | ${media(andarPorPartida[k]).toStringAsFixed(1)} '
        '| ${media(turnosPorPartida[k]).toStringAsFixed(0)} |',
      );
    }
    final venceram = ateVencer.where((n) => n != 999).toList()..sort();
    buf
      ..writeln()
      ..writeln(
        'Venceram em até $partidasPorJogador partidas: '
        '${venceram.length}/$jogadores',
      )
      ..writeln(
        'Partidas até a 1ª vitória: mediana '
        '${venceram.isEmpty ? '-' : venceram[venceram.length ~/ 2]}, '
        'p25 ${venceram.isEmpty ? '-' : venceram[venceram.length ~/ 4]}, '
        'p75 ${venceram.isEmpty ? '-' : venceram[venceram.length * 3 ~/ 4]}',
      )
      ..writeln('Andares: ${Regras.totalAndares}')
      ..writeln(
        'Andar de morte na 1ª partida: ${_histograma(andarPorPartida[0])}',
      )
      ..writeln(
        'Andar de morte na 5ª partida: ${_histograma(andarPorPartida[4 < partidasPorJogador ? 4 : 0])}',
      );
    // ignore: avoid_print
    print(buf);
  }, timeout: Timeout.none);
}
