import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/evento.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/modelos/partida.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/game/tipos.dart';
import 'package:masmorra_viva/ia/config_ia.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/combate/tela_combate.dart';
import 'package:material_ui/material_ui.dart';

class _FonteBloqueada implements FonteConteudo {
  _FonteBloqueada(this._local);

  final FonteLocal _local;
  final Completer<void> _liberarAndar = Completer<void>();

  void liberar() {
    if (!_liberarAndar.isCompleted) {
      _liberarAndar.complete();
    }
  }

  @override
  Future<Andar> gerarAndar(ContextoAndar contexto) async {
    await _liberarAndar.future;
    return _local.gerarAndar(contexto);
  }

  @override
  Future<Veredito> julgarFeitico(ContextoFeitico contexto) =>
      _local.julgarFeitico(contexto);

  @override
  Future<NomeItem> batizarItem(
    ItemSorteado item, {
    String tema = 'Masmorra Viva',
  }) => _local.batizarItem(item, tema: tema);

  @override
  Future<ConteudoChefe> gerarChefe(ResumoPartida resumo) =>
      _local.gerarChefe(resumo);
}

void main() {
  late String fallbackJson;

  setUpAll(() {
    fallbackJson = File('assets/fallback.json').readAsStringSync();
  });

  group('Integração da partida offline (FonteLocal)', () {
    test('resolve 8 andares completos até o chefe com FonteLocal e semente fixa sem exceções', () async {
      const sementeFixa = 42;
      final container = ProviderContainer(
        overrides: [
          fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
          configIaProvider.overrideWithValue(
            const ConfigIa(baseUrl: '', apiKey: '', modelo: ''),
          ),
          fonteLocalProvider.overrideWithValue(
            FonteLocal(fallbackJson, Rng(sementeFixa)),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Configura melhorias da Taverna via metaProvider para que o autoplay
      // simples (sem itens nem feitiços) atravesse os 8 andares e vença o chefe.
      container
          .read(metaProvider.notifier)
          .definirMeta(
            const Meta(
              niveisMelhorias: {
                Melhoria.coracaoDePedra: 6,
                Melhoria.bracoForte: 6,
                Melhoria.peleGrossa: 4,
                Melhoria.mochilaVelha: 3,
              },
            ),
          );

      final controlador = container.read(partidaProvider.notifier);
      controlador.novaPartida(sementeFixa);

      final monstrosEnfrentados = <String>[];
      var andaresVisitados = 0;

      while (true) {
        final partidaAtual = container.read(partidaProvider)!;
        final alcancaveis = salasAlcancaveis(
          partidaAtual.mapa,
          partidaAtual.salaAtual,
        );
        if (alcancaveis.isEmpty) {
          break;
        }

        // Prefere fogueira quando está abaixo de 80% da vida máxima.
        final proximaSala = alcancaveis.firstWhere(
          (sala) =>
              sala.tipo == TipoSala.fogueira &&
              partidaAtual.heroi.pv < partidaAtual.heroi.pvMax * 0.8,
          orElse: () => alcancaveis.first,
        );

        await controlador.entrarSalaComConteudo(proximaSala);
        andaresVisitados++;

        final partidaNaSala = container.read(partidaProvider)!;
        final salaAtual = partidaNaSala.salaAtual!;

        if (salaAtual.tipo == TipoSala.combate ||
            salaAtual.tipo == TipoSala.chefe) {
          final combate = controlador.combateAtual!;
          expect(combate.monstro.conteudo, isNot(monstroFixoConteudo));
          monstrosEnfrentados.add(combate.monstro.conteudo.nome);

          if (salaAtual.tipo == TipoSala.chefe) {
            expect(combate.monstro.ehChefe, isTrue);
            expect(partidaNaSala.chefe, isNotNull);
            expect(partidaNaSala.chefe!.falasFases, hasLength(3));
          }

          var turnos = 0;
          while (controlador.combateAtual!.resultado ==
                  ResultadoCombate.emAndamento &&
              turnos < 60) {
            final heroi = controlador.combateAtual!.heroi;
            if (heroi.pv <= heroi.pvMax * 0.5 && heroi.pocoes > 0) {
              controlador.usarPocao();
            } else {
              controlador.golpear(0);
            }
            turnos++;
          }

          expect(
            controlador.combateAtual!.resultado,
            ResultadoCombate.vitoria,
            reason:
                'Autoplay deveria vencer no andar ${salaAtual.andar} '
                '(monstro: ${combate.monstro.conteudo.nome})',
          );

          if (salaAtual.tipo == TipoSala.chefe) {
            controlador.terminar();
            break;
          }
          controlador.resolverSala();
        } else if (salaAtual.tipo == TipoSala.evento) {
          expect(salaAtual.evento, isNotNull);
          expect(salaAtual.evento!.opcoes, hasLength(3));
          final resultadoEvento = aplicarOpcao(
            partidaNaSala,
            salaAtual.evento!.opcoes.first,
            Rng(partidaNaSala.semente, avancos: partidaNaSala.contadorRng),
          );
          expect(resultadoEvento.partida, isNotNull);
          controlador.resolverSala();
        } else {
          controlador.resolverSala();
        }
      }

      final partidaFinal = container.read(partidaProvider)!;
      expect(andaresVisitados, Regras.totalAndares);
      expect(monstrosEnfrentados, isNotEmpty);
      expect(partidaFinal.monstrosDerrotados, isNotEmpty);
      expect(partidaFinal.chefe, isNotNull);
      expect(partidaFinal.chefe!.falasFases, hasLength(3));
      expect(partidaFinal.terminada, isTrue);
      expect(Partida.fromJson(partidaFinal.toJson()), partidaFinal);
      expect(container.read(metaProvider).recorde.vitorias, 1);
    });
  });

  group('TelaCombate com conteúdo gerado', () {
    testWidgets(
      'renderiza MonstroMontado, nome, falaEntrada, selo de fraqueza e dispara golpe() ao atacar',
      (WidgetTester tester) async {
        const sementeFixa = 7;
        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            configIaProvider.overrideWithValue(
              const ConfigIa(baseUrl: '', apiKey: '', modelo: ''),
            ),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(sementeFixa)),
            ),
          ],
        );
        addTearDown(container.dispose);

        final controlador = container.read(partidaProvider.notifier);
        final partida = controlador.novaPartida(sementeFixa);
        final primeiraSala = salasAlcancaveis(partida.mapa, null).first;
        await controlador.entrarSalaComConteudo(primeiraSala);

        final monstroGerado = controlador.combateAtual!.monstro.conteudo;
        expect(monstroGerado, isNot(monstroFixoConteudo));

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: criarTemaMasmorra(),
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(400, 800),
                  disableAnimations: true,
                ),
                child: TelaCombate(),
              ),
            ),
          ),
        );
        await tester.pump();

        final finderInimigo = find.byWidgetPredicate(
          (w) =>
              w is MonstroMontado &&
              w.aparencia == monstroGerado.aparencia &&
              w.controlador != null,
        );
        expect(finderInimigo, findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is TextoContornado && w.texto == monstroGerado.nome,
          ),
          findsOneWidget,
        );
        expect(find.text(monstroGerado.falaEntrada), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Selo &&
                w.texto == 'Fraca a ${fraquezaDe(monstroGerado.elemento).name}',
          ),
          findsOneWidget,
        );

        final monstroWidget = tester.widget<MonstroMontado>(finderInimigo);
        expect(monstroWidget.aparencia, monstroGerado.aparencia);
        expect(monstroWidget.controlador, isNotNull);
        final golpesAntes = monstroWidget.controlador!.contadorGolpes;

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Investida',
          ),
        );
        await tester.pump();

        expect(monstroWidget.controlador!.contadorGolpes, golpesAntes + 1);

        // Avança o timer de flash do MonstroMontado para encerrar sem timers pendentes.
        await tester.pump(Tempos.flash);
      },
    );

    testWidgets(
      'exibe estado de carregamento enquanto a sala aguarda conteúdo pré-gerado',
      (WidgetTester tester) async {
        const sementeFixa = 11;
        final local = FonteLocal(fallbackJson, Rng(sementeFixa));
        final fonteBloqueada = _FonteBloqueada(local);
        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(local),
            fonteConteudoProvider.overrideWithValue(fonteBloqueada),
          ],
        );
        addTearDown(() {
          fonteBloqueada.liberar();
          container.dispose();
        });

        final controlador = container.read(partidaProvider.notifier);
        final partida = controlador.novaPartida(sementeFixa);
        final primeiraSala = salasAlcancaveis(partida.mapa, null).first;
        final entradaFuture = controlador.entrarSalaComConteudo(primeiraSala);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: criarTemaMasmorra(),
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(400, 800),
                  disableAnimations: true,
                ),
                child: TelaCombate(),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.byWidgetPredicate(
            (w) =>
                w is TextoContornado &&
                w.texto == 'A masmorra está se formando…',
          ),
          findsOneWidget,
        );

        fonteBloqueada.liberar();
        await entradaFuture;
        await tester.pump();

        final aparenciaInimigo =
            controlador.combateAtual!.monstro.conteudo.aparencia;
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is MonstroMontado &&
                w.aparencia == aparenciaInimigo &&
                w.controlador != null,
          ),
          findsOneWidget,
        );
      },
    );
  });
}
