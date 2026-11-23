import 'dart:io';

// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/feitico.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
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
        expect(fallback!.efeitoAplicado, EfeitoFeitico.nada);
        expect(fallback!.valor, 0);
        expect(controller.combateAtual!.feiticosRestantes, 0);
      });
    });
  });
}
