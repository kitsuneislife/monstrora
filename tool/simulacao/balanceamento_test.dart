// Simulador de balanceamento: joga muitas partidas com dois bots (burro e
// esperto) sobre a FonteLocal e imprime taxa de vitória, andar alcançado,
// turnos por combate e partidas até a 1ª vitória para cada bot.
//
// Não roda no `tool/check.sh`. Uso:
//   SIM_JOGADORES=200 SIM_PARTIDAS=10 flutter test tool/simulacao/balanceamento_test.dart
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/game/taverna.dart' as taverna;
import 'package:masmorra_viva/game/tipos.dart';
import 'package:masmorra_viva/ia/config_ia.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';

enum _PoliticaBot { burro, esperto }

class _Partida {
  _Partida(this.andar, this.vitoria, this.turnos, this.combates, this.ouro);

  final int andar;
  final bool vitoria;
  final int turnos;
  final int combates;
  final int ouro;
}

class _ResumoBot {
  _ResumoBot({
    required this.nome,
    required this.vitoriaPrimeiraPct,
    required this.tabela,
  });

  final String nome;
  final double vitoriaPrimeiraPct;
  final String tabela;
}

void _agirBotEsperto(PartidaController ctl) {
  final combate = ctl.combateAtual!;
  final heroi = combate.heroi;
  final ativa = heroi.criaturaAtiva;
  final monstro = combate.monstro;

  // 1. Poção a 40% de PV.
  if (heroi.pv <= heroi.pvMax * 0.4 && heroi.pocoes > 0) {
    ctl.usarPocao();
    return;
  }

  // 2. Contra intenção `carregar` em desvantagem: troca para quem resiste,
  //    ou defende na hora que o golpe carregado vai cair.
  final multInimigo = multiplicadorTipo(monstro.elemento, ativa.elemento);
  if (combate.intencao.tipo == TipoIntencao.carregar &&
      multInimigo > Regras.multNeutro) {
    int? melhorTroca;
    var menorMult = multInimigo;
    for (var j = 0; j < heroi.equipe.length; j++) {
      if (j == heroi.ativa || heroi.equipe[j].desmaiada) continue;
      final multCandidata = multiplicadorTipo(
        monstro.elemento,
        heroi.equipe[j].elemento,
      );
      if (multCandidata < menorMult) {
        menorMult = multCandidata;
        melhorTroca = j;
      }
    }
    if (melhorTroca != null) {
      ctl.trocar(melhorTroca);
      return;
    }
    if (combate.monstroCarregando) {
      ctl.defender();
      return;
    }
  }

  // 3. Doma quando a chance é >= 0,5, tem isca e a equipe tem vaga.
  final chanceDomar = ctl.chanceDomarAtual;
  if (chanceDomar != null &&
      chanceDomar >= 0.5 &&
      heroi.equipe.length < Regras.maxEquipe) {
    ctl.domar();
    return;
  }

  // 4. Melhor golpe disponível considerando multiplicador de tipo.
  final golpes = ativa.golpes;
  var melhorIndice = 0;
  var melhorPontuacao = -1.0;
  for (var i = 0; i < golpes.length; i++) {
    final golpe = golpes[i];
    if (golpe.ehForte && ativa.recargaForte > 0) continue;
    final mult = multiplicadorTipo(golpe.elemento, monstro.elemento);
    final pontuacao = golpe.poder * mult;
    if (pontuacao > melhorPontuacao) {
      melhorPontuacao = pontuacao;
      melhorIndice = i;
    }
  }
  ctl.golpear(melhorIndice);
}

Future<_Partida> _jogar(
  ProviderContainer c,
  int semente,
  _PoliticaBot politica,
) async {
  final ctl = c.read(partidaProvider.notifier);
  const iniciais = [Elemento.fogo, Elemento.gelo, Elemento.terra];
  ctl.novaPartida(semente, inicial: iniciais[semente.abs() % iniciais.length]);
  final rng = Rng(semente * 7919 + 1);
  var turnos = 0;
  var combates = 0;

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
      case TipoSala.combate || TipoSala.elite || TipoSala.chefe:
        combates++;
        while (ctl.combateAtual!.resultado == ResultadoCombate.emAndamento &&
            turnos < 100000) {
          if (politica == _PoliticaBot.burro) {
            ctl.golpear(0);
          } else {
            _agirBotEsperto(ctl);
          }
          turnos++;
        }
        final res = ctl.combateAtual!.resultado;
        if (res == ResultadoCombate.derrota) {
          ctl.terminar(vitoria: false);
          return _fim(c, sala.andar, false, turnos, combates);
        }
        if (sala.tipo == TipoSala.chefe) {
          ctl.terminar();
          return _fim(c, sala.andar, true, turnos, combates);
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
        if (depois.heroi.todaEquipeDesmaiada || depois.terminada) {
          ctl.terminar(vitoria: false);
          return _fim(c, sala.andar, false, turnos, combates);
        }
        ctl.resolverSala();
    }
  }
  final p = c.read(partidaProvider)!;
  return _fim(c, p.salaAtual?.andar ?? 1, false, turnos, combates);
}

_Partida _fim(
  ProviderContainer c,
  int andar,
  bool vitoria,
  int turnos,
  int combates,
) {
  return _Partida(andar, vitoria, turnos, combates, c.read(metaProvider).ouro);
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

Future<_ResumoBot> _simularBot({
  required _PoliticaBot politica,
  required int jogadores,
  required int partidasPorJogador,
  required String fallback,
}) async {
  final nome = politica == _PoliticaBot.burro ? 'Bot burro' : 'Bot esperto';
  final ateVencer = <int>[];
  final andarPorPartida = List.generate(partidasPorJogador, (_) => <int>[]);
  final vitoriasPorPartida = List.filled(partidasPorJogador, 0);
  final turnosPorPartida = List.generate(partidasPorJogador, (_) => <int>[]);
  final combatesPorPartida = List.generate(partidasPorJogador, (_) => <int>[]);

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
      final r = await _jogar(c, j * 1000 + k, politica);
      andarPorPartida[k].add(r.andar);
      turnosPorPartida[k].add(r.turnos);
      combatesPorPartida[k].add(r.combates);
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
    ..writeln('### $nome')
    ..writeln(
      'Jogadores: $jogadores · partidas por jogador: $partidasPorJogador',
    )
    ..writeln(
      '| Partida | Vitórias | Andar médio | Turnos/combate | Turnos/partida |',
    )
    ..writeln('|---|---|---|---|---|');
  for (var k = 0; k < partidasPorJogador; k++) {
    final pct = (100 * vitoriasPorPartida[k] / jogadores).toStringAsFixed(1);
    final totalTurnos = turnosPorPartida[k].reduce((a, b) => a + b);
    final totalCombates = combatesPorPartida[k].reduce((a, b) => a + b);
    final turnosCombate = totalCombates == 0
        ? 0.0
        : totalTurnos / totalCombates;
    buf.writeln(
      '| ${k + 1} | $pct% | ${media(andarPorPartida[k]).toStringAsFixed(1)} '
      '| ${turnosCombate.toStringAsFixed(1)} '
      '| ${media(turnosPorPartida[k]).toStringAsFixed(0)} |',
    );
  }
  final venceram = ateVencer.where((n) => n != 999).toList()..sort();
  final idxQuinta = 4 < partidasPorJogador ? 4 : 0;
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
      'Andar de morte na ${idxQuinta + 1}ª partida: ${_histograma(andarPorPartida[idxQuinta])}',
    );

  return _ResumoBot(
    nome: nome,
    vitoriaPrimeiraPct: 100 * vitoriasPorPartida[0] / jogadores,
    tabela: buf.toString(),
  );
}

void main() {
  final jogadores =
      int.tryParse(Platform.environment['SIM_JOGADORES'] ?? '') ?? 200;
  final partidasPorJogador =
      int.tryParse(Platform.environment['SIM_PARTIDAS'] ?? '') ?? 10;
  final fallback = File('assets/fallback.json').readAsStringSync();

  test(
    'simula $jogadores jogadores x $partidasPorJogador partidas (burro vs esperto)',
    () async {
      final burro = await _simularBot(
        politica: _PoliticaBot.burro,
        jogadores: jogadores,
        partidasPorJogador: partidasPorJogador,
        fallback: fallback,
      );
      final esperto = await _simularBot(
        politica: _PoliticaBot.esperto,
        jogadores: jogadores,
        partidasPorJogador: partidasPorJogador,
        fallback: fallback,
      );

      // ignore: avoid_print
      print('${burro.tabela}\n${esperto.tabela}');

      final diferenca = esperto.vitoriaPrimeiraPct - burro.vitoriaPrimeiraPct;
      expect(
        diferenca,
        greaterThanOrEqualTo(10.0),
        reason:
            'Vitória do bot esperto na 1ª partida (${esperto.vitoriaPrimeiraPct.toStringAsFixed(1)}%) '
            'deveria superar a do bot burro (${burro.vitoriaPrimeiraPct.toStringAsFixed(1)}%) '
            'em pelo menos 10 pp.',
      );
    },
    timeout: Timeout.none,
  );
}
