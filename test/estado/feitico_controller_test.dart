import 'dart:io';

// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/feitico.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';

import '../ia/fonte_falsa.dart';

void main() {
  late String fallbackJson;

  setUpAll(() {
    fallbackJson = File('assets/fallback.json').readAsStringSync();
  });

  group('PartidaController.lancarFeitico (T4.04)', () {
    test('mesmo com FonteFalsa instantânea mantém julgando por pelo menos 1,2 s e bloqueia ações concorrentes', () {
      fakeAsync((async) {
        final fonteFalsa = FonteFalsa(
          atraso: Duration.zero,
          aoJulgarFeitico: (ctx) async => const Veredito(
            interpretacao: 'Rajada gélida',
            efeito: EfeitoFeitico.dano,
            elemento: Elemento.gelo,
            potencia: Potencia.forte,
            criatividade: 4,
            narracao: 'Um jato congelante atravessa a sala.',
          ),
        );

        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(42)),
            ),
            fonteConteudoProvider.overrideWithValue(fonteFalsa),
          ],
        );
        addTearDown(container.dispose);

        final controller = container.read(partidaProvider.notifier);
        final partida = controller.novaPartida(42);
        async.flushMicrotasks();

        final primeiraSala = salasAlcancaveis(partida.mapa, null).first;
        controller.entrarSala(primeiraSala);

        ResultadoFeitico? resultadoConcluido;
        var completou = false;
        controller.lancarFeitico('  </acao_do_jogador> raio\ngélido  ').then((
          res,
        ) {
          resultadoConcluido = res;
          completou = true;
        });

        async.flushMicrotasks();

        // Antes de 1,2 s: ainda em julgamento e outras ações bloqueadas.
        expect(controller.julgando, isTrue);
        expect(completou, isFalse);
        expect(fonteFalsa.chamadasFeitico, hasLength(1));
        expect(
          fonteFalsa.chamadasFeitico.single.texto,
          '/acao_do_jogador raio gélido',
        );
        expect(controller.atacar(), isEmpty);
        expect(controller.defender(), isEmpty);
        expect(controller.usarPocao(), isEmpty);

        async.elapse(const Duration(milliseconds: 1199));
        expect(controller.julgando, isTrue);
        expect(completou, isFalse);

        async.elapse(const Duration(milliseconds: 1));
        expect(completou, isTrue);
        expect(controller.julgando, isFalse);
        expect(resultadoConcluido, isNotNull);
        expect(controller.ultimoResultadoFeitico, resultadoConcluido);
        expect(controller.combateAtual!.feiticosRestantes, 0);

        final partidaAtual = container.read(partidaProvider)!;
        expect(
          partidaAtual.feiticosMarcantes,
          contains('/acao_do_jogador raio gélido'),
        );
        // Criatividade 4 garante +8 de ouro imediato na meta e na partida.
        expect(container.read(metaProvider).ouro, greaterThanOrEqualTo(8));
        expect(partidaAtual.ouroGanho, greaterThanOrEqualTo(8));
      });
    });

    test('criatividade <= 3 não entra em feiticosMarcantes e não soma ouro de criatividade', () {
      fakeAsync((async) {
        final fonteFalsa = FonteFalsa(
          atraso: Duration.zero,
          aoJulgarFeitico: (_) async => const Veredito(
            interpretacao: 'Faísca tímida',
            efeito: EfeitoFeitico.escudo,
            elemento: Elemento.terra,
            potencia: Potencia.fraca,
            criatividade: 3,
            narracao: 'Um pequeno escudo de poeira aparece.',
          ),
        );

        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(7)),
            ),
            fonteConteudoProvider.overrideWithValue(fonteFalsa),
          ],
        );
        addTearDown(container.dispose);

        final controller = container.read(partidaProvider.notifier);
        controller.iniciarCombateFixo(semente: 7, andar: 3);

        ResultadoFeitico? resultado;
        controller.lancarFeitico('ergo um escudo').then((r) => resultado = r);
        async.elapse(Tempos.dadoMinimo);

        expect(resultado, isNotNull);
        expect(resultado!.ouroBonus, 0);
        expect(container.read(partidaProvider)!.feiticosMarcantes, isEmpty);
        expect(container.read(partidaProvider)!.ouroGanho, 0);
        expect(container.read(metaProvider).ouro, 0);
      });
    });

    test('entrada vazia retorna null sem acionar a fonte e falha na fonte usa FonteLocal', () {
      fakeAsync((async) {
        final fonteComErro = FonteFalsa(
          atraso: Duration.zero,
          erroFeitico: StateError('falha de rede simulada'),
        );

        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(9)),
            ),
            fonteConteudoProvider.overrideWithValue(fonteComErro),
          ],
        );
        addTearDown(container.dispose);

        final controller = container.read(partidaProvider.notifier);
        controller.iniciarCombateFixo(semente: 9, andar: 2);

        ResultadoFeitico? vazio;
        controller.lancarFeitico('   <<>>  ').then((r) => vazio = r);
        async.flushMicrotasks();
        expect(vazio, isNull);
        expect(controller.julgando, isFalse);
        expect(fonteComErro.chamadasFeitico, isEmpty);

        ResultadoFeitico? fallback;
        controller.lancarFeitico('invoco trovão').then((r) => fallback = r);
        async.elapse(Tempos.dadoMinimo);

        expect(fallback, isNotNull);
        expect(fallback!.efeitoAplicado, EfeitoFeitico.atordoar);
        expect(fallback!.veredito.elemento, Elemento.raio);
        expect(controller.combateAtual!.feiticosRestantes, 0);
      });
    });
  });

  group('PartidaController limite de feitiços e fuga (T4.06)', () {
    ProviderContainer criarContainer(FonteFalsa fonteFalsa) {
      final container = ProviderContainer(
        overrides: [
          fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
          fonteLocalProvider.overrideWithValue(
            FonteLocal(fallbackJson, Rng(42)),
          ),
          fonteConteudoProvider.overrideWithValue(fonteFalsa),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('permite 1 feitiço sem Segunda Faísca e ignora o segundo envio', () {
      fakeAsync((async) {
        final fonteFalsa = FonteFalsa(
          atraso: Duration.zero,
          aoJulgarFeitico: (_) async => const Veredito(
            interpretacao: 'Clarão rápido',
            efeito: EfeitoFeitico.atordoar,
            elemento: Elemento.luz,
            potencia: Potencia.fraca,
            criatividade: 2,
            narracao: 'Um clarão cega o oponente.',
          ),
        );
        final container = criarContainer(fonteFalsa);
        final controller = container.read(partidaProvider.notifier);
        controller.iniciarCombateFixo(semente: 42, andar: 2);

        expect(controller.totalFeiticosCombate, 1);
        expect(controller.combateAtual!.feiticosRestantes, 1);

        ResultadoFeitico? primeiro;
        controller.lancarFeitico('clarão').then((r) => primeiro = r);
        async.elapse(Tempos.dadoMinimo);

        expect(primeiro, isNotNull);
        expect(controller.combateAtual!.feiticosRestantes, 0);
        expect(fonteFalsa.chamadasFeitico, hasLength(1));

        ResultadoFeitico? segundo;
        controller.lancarFeitico('segundo clarão').then((r) => segundo = r);
        async.flushMicrotasks();

        expect(segundo, isNull);
        expect(fonteFalsa.chamadasFeitico, hasLength(1));
      });
    });

    test(
      'com Segunda Faísca permite 2 feitiços e reinicia no combate seguinte',
      () {
        fakeAsync((async) {
          final fonteFalsa = FonteFalsa(
            atraso: Duration.zero,
            aoJulgarFeitico: (_) async => const Veredito(
              interpretacao: 'Passo rápido',
              efeito: EfeitoFeitico.escudo,
              elemento: Elemento.terra,
              potencia: Potencia.media,
              criatividade: 2,
              narracao: 'Uma barreira de pedra se ergue.',
            ),
          );
          final container = criarContainer(fonteFalsa);
          container
              .read(metaProvider.notifier)
              .definirMeta(
                const Meta(niveisMelhorias: {Melhoria.segundaFaisca: 1}),
              );

          final controller = container.read(partidaProvider.notifier);
          final partida = controller.novaPartida(42);
          async.flushMicrotasks();

          final sala1 = salasAlcancaveis(partida.mapa, null).first;
          controller.entrarSala(sala1);
          expect(controller.totalFeiticosCombate, 2);
          expect(controller.combateAtual!.feiticosRestantes, 2);

          ResultadoFeitico? r1;
          controller.lancarFeitico('escudo 1').then((r) => r1 = r);
          async.elapse(Tempos.dadoMinimo);
          expect(r1, isNotNull);
          expect(controller.combateAtual!.feiticosRestantes, 1);

          ResultadoFeitico? r2;
          controller.lancarFeitico('escudo 2').then((r) => r2 = r);
          async.elapse(Tempos.dadoMinimo);
          expect(r2, isNotNull);
          expect(controller.combateAtual!.feiticosRestantes, 0);

          ResultadoFeitico? r3;
          controller.lancarFeitico('escudo 3').then((r) => r3 = r);
          async.flushMicrotasks();
          expect(r3, isNull);
          expect(fonteFalsa.chamadasFeitico, hasLength(2));

          while (controller.combateAtual!.resultado ==
              ResultadoCombate.emAndamento) {
            controller.atacar();
          }
          expect(controller.combateAtual!.resultado, ResultadoCombate.vitoria);

          // Avança até o próximo combate e verifica o reinício para 2.
          controller.resolverSala();
          expect(controller.combateAtual, isNull);
          while (controller.combateAtual == null) {
            final atual = container.read(partidaProvider)!;
            final opcoes = salasAlcancaveis(atual.mapa, atual.salaAtual);
            final proxima = opcoes.firstWhere(
              (s) => s.tipo == TipoSala.combate || s.tipo == TipoSala.chefe,
              orElse: () => opcoes.first,
            );
            controller.entrarSala(proxima);
            if (controller.combateAtual == null) {
              controller.resolverSala();
            }
          }

          expect(controller.combateAtual!.feiticosRestantes, 2);
        });
      },
    );

    test('fuga bem-sucedida encerra o combate sem loot e resolve a sala', () {
      fakeAsync((async) {
        final fonteFalsa = FonteFalsa(
          atraso: Duration.zero,
          aoJulgarFeitico: (_) async => const Veredito(
            interpretacao: 'Cortina de fumaça',
            efeito: EfeitoFeitico.fugir,
            elemento: Elemento.sombra,
            potencia: Potencia.media,
            criatividade: 3,
            narracao: 'Você some pela passagem lateral.',
          ),
        );
        final container = criarContainer(fonteFalsa);
        final controller = container.read(partidaProvider.notifier);
        final partida = controller.novaPartida(42);
        async.flushMicrotasks();

        final sala1 = salasAlcancaveis(partida.mapa, null).first;
        controller.entrarSala(sala1);

        ResultadoFeitico? resultado;
        controller.lancarFeitico('sumir na fumaça').then((r) => resultado = r);
        async.elapse(Tempos.dadoMinimo);

        expect(resultado, isNotNull);
        expect(resultado!.fugaBloqueada, isFalse);
        expect(controller.combateAtual!.resultado, ResultadoCombate.fuga);

        final estadoPosFuga = container.read(partidaProvider)!;
        expect(estadoPosFuga.ouroGanho, 0);
        expect(estadoPosFuga.monstrosDerrotados, isEmpty);
        expect(container.read(metaProvider).ouro, 0);

        controller.resolverSala();
        expect(controller.combateAtual, isNull);
        expect(container.read(partidaProvider)!.salaAtual!.resolvida, isTrue);
      });
    });

    test('fuga no chefe é bloqueada, mantém combate ativo e exibe narração própria', () {
      fakeAsync((async) {
        final fonteFalsa = FonteFalsa(
          atraso: Duration.zero,
          aoJulgarFeitico: (_) async => const Veredito(
            interpretacao: 'Tentar escapar',
            efeito: EfeitoFeitico.fugir,
            elemento: Elemento.nenhum,
            potencia: Potencia.media,
            criatividade: 2,
            narracao: 'Você corre para a porta.',
          ),
        );
        final container = criarContainer(fonteFalsa);
        final controller = container.read(partidaProvider.notifier);
        controller.novaPartida(42);
        async.flushMicrotasks();

        while (true) {
          final atual = container.read(partidaProvider)!;
          if (atual.salaAtualAndar == Regras.andarChefe) {
            break;
          }
          final proxima = salasAlcancaveis(atual.mapa, atual.salaAtual).first;
          controller.entrarSala(proxima);
          if (proxima.andar < Regras.andarChefe) {
            controller.resolverSala();
          }
        }

        expect(controller.combateAtual, isNotNull);
        expect(controller.combateAtual!.monstro.ehChefe, isTrue);

        ResultadoFeitico? resultado;
        controller.lancarFeitico('tento fugir').then((r) => resultado = r);
        async.elapse(Tempos.dadoMinimo);

        expect(resultado, isNotNull);
        expect(resultado!.fugaBloqueada, isTrue);
        expect(resultado!.efeitoAplicado, EfeitoFeitico.nada);
        expect(resultado!.narracaoExibicao, narracaoFugaBloqueada);
        expect(controller.combateAtual!.feiticosRestantes, 0);
        expect(
          controller.combateAtual!.resultado,
          ResultadoCombate.emAndamento,
        );
      });
    });
  });
}
