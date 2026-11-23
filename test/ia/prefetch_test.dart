import 'dart:io';

// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/partida.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ia/prefetch.dart';

import 'fonte_falsa.dart';

void main() {
  late String fallbackJson;

  setUpAll(() {
    fallbackJson = File('assets/fallback.json').readAsStringSync();
  });

  FonteLocal criarLocal([int semente = 42]) =>
      FonteLocal(fallbackJson, Rng(semente));

  group('Prefetch', () {
    test('iniciar dispara andares 1 e 2 e obterAndar(1) reutiliza cache sem chamar duas vezes', () {
      fakeAsync((async) {
        final mapa = gerarMapa(Rng(42));
        final fonte = FonteFalsa(atrasoAndar: const Duration(seconds: 1));
        final prefetch = Prefetch(fonte: fonte, local: criarLocal());

        prefetch.iniciar(mapa);

        expect(fonte.chamadasParaAndar(1), 1);
        expect(fonte.chamadasParaAndar(2), 1);

        Andar? resultado1;
        prefetch.obterAndar(1, mapa).then((a) => resultado1 = a);

        async.elapse(const Duration(seconds: 1));
        expect(resultado1, isNotNull);
        expect(fonte.chamadasParaAndar(1), 1);
        expect(resultado1!.salas, isNotEmpty);
        expect(resultado1!.salas.first.monstro?.nome, startsWith('Goblin 1-'));

        // Chamar obterAndar(1) de novo continua sem refazer a chamada remota.
        Andar? resultadoRepetido;
        prefetch.obterAndar(1, mapa).then((a) => resultadoRepetido = a);
        async.flushMicrotasks();
        expect(resultadoRepetido, resultado1);
        expect(fonte.chamadasParaAndar(1), 1);
      });
    });

    test('andar 1 acima de 3 s faz fallback para FonteLocal no limite inicial', () {
      fakeAsync((async) {
        final mapa = gerarMapa(Rng(42));
        final fonteLenta = FonteFalsa(atrasoAndar: const Duration(seconds: 5));
        final local = criarLocal(7);
        final prefetch = Prefetch(fonte: fonteLenta, local: local);

        prefetch.iniciar(mapa);
        expect(fonteLenta.chamadasParaAndar(1), 1);

        Andar? andar1;
        prefetch.obterAndar(1, mapa).then((a) => andar1 = a);

        async.elapse(const Duration(milliseconds: 2900));
        expect(andar1, isNull);

        async.elapse(const Duration(milliseconds: 200));
        expect(andar1, isNotNull);
        expect(andar1!.salas, isNotEmpty);
        // O monstro veio do fallback local, não do padrão 'Goblin 1-x' da FonteFalsa.
        expect(
          andar1!.salas.first.monstro?.nome,
          isNot(startsWith('Goblin 1-')),
        );

        // Avança o resto do timer lento para garantir ausência de erros soltos.
        async.elapse(const Duration(seconds: 3));
      });
    });

    test(
      'erro na fonte principal cai no fallback local sem exceção não tratada',
      () async {
        final mapa = gerarMapa(Rng(42));
        final fonteComErro = FonteFalsa(
          erroAndar: StateError('falha simulada no andar'),
          erroChefe: StateError('falha simulada no chefe'),
        );
        final prefetch = Prefetch(fonte: fonteComErro, local: criarLocal());

        prefetch.iniciar(mapa);
        prefetch.agendarChefe(const ResumoPartida());

        final andar1 = await prefetch.obterAndar(1, mapa);
        final chefe = await prefetch.obterChefe(const ResumoPartida());

        expect(andar1.salas, isNotEmpty);
        expect(chefe.monstro.nome, isNotEmpty);
        expect(chefe.falasFases, hasLength(3));
      },
    );
  });

  group('PartidaController com Prefetch', () {
    test('novaPartida pré-gera 1 e 2, entrar no andar 2 dispara 3 e entrar no 3 não repete gerarAndar(3)', () {
      fakeAsync((async) {
        final fonte = FonteFalsa(atrasoAndar: const Duration(seconds: 1));
        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(criarLocal()),
            fonteConteudoProvider.overrideWithValue(fonte),
          ],
        );
        addTearDown(container.dispose);

        final controller = container.read(partidaProvider.notifier);
        controller.novaPartida(42);

        expect(fonte.chamadasParaAndar(1), 1);
        expect(fonte.chamadasParaAndar(2), 1);
        expect(fonte.chamadasParaAndar(3), 0);

        // Prepara andar inicial (1 s < limite de 3 s).
        Partida? preparada;
        controller.prepararAndarInicial().then((p) => preparada = p);
        async.elapse(const Duration(seconds: 1));
        expect(preparada, isNotNull);
        expect(
          preparada!.mapa.salasDoAndar(1).every((s) => s.monstro != null),
          isTrue,
        );

        // Entra na sala do andar 1 (já materializada) -> dispara andar 2 (já agendado).
        final sala1 = salasAlcancaveis(preparada!.mapa, null).first;
        var entrou1 = false;
        controller.entrarSalaComConteudo(sala1).then((_) => entrou1 = true);
        async.flushMicrotasks();
        expect(entrou1, isTrue);
        expect(fonte.chamadasParaAndar(1), 1);
        expect(fonte.chamadasParaAndar(2), 1);
        expect(
          controller.combateAtual?.monstro.conteudo.nome,
          startsWith('Goblin 1-'),
        );

        // Entra no andar 2 -> dispara pré-geração do andar 3.
        final apos1 = container.read(partidaProvider)!;
        final sala2 = salasAlcancaveis(apos1.mapa, apos1.salaAtual).first;
        var entrou2 = false;
        controller.entrarSalaComConteudo(sala2).then((_) => entrou2 = true);
        async.elapse(const Duration(seconds: 1));
        expect(entrou2, isTrue);
        expect(fonte.chamadasParaAndar(2), 1);
        expect(fonte.chamadasParaAndar(3), 1);

        // Entra no andar 3 -> reutiliza o andar 3 pré-gerado, sem chamar gerarAndar(3) de novo.
        final apos2 = container.read(partidaProvider)!;
        final sala3 = salasAlcancaveis(apos2.mapa, apos2.salaAtual).first;
        var entrou3 = false;
        controller.entrarSalaComConteudo(sala3).then((_) => entrou3 = true);
        async.elapse(const Duration(seconds: 1));
        expect(entrou3, isTrue);
        expect(controller.carregandoSala, isFalse);
        expect(fonte.chamadasParaAndar(3), 1);
        expect(fonte.chamadasParaAndar(4), 1);
      });
    });

    test('entrar no andar 6 dispara gerarChefe uma única vez e andar 8 usa o chefe pré-gerado', () {
      fakeAsync((async) {
        final fonte = FonteFalsa(
          atrasoAndar: const Duration(milliseconds: 500),
          atrasoChefe: const Duration(milliseconds: 500),
        );
        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(criarLocal()),
            fonteConteudoProvider.overrideWithValue(fonte),
          ],
        );
        addTearDown(container.dispose);

        final controller = container.read(partidaProvider.notifier);
        controller.novaPartida(42);

        // Avança do andar 1 ao andar 8 escolhendo a primeira sala alcançável em cada passo.
        for (var andar = 1; andar <= 8; andar++) {
          final atual = container.read(partidaProvider)!;
          final proxima = salasAlcancaveis(atual.mapa, atual.salaAtual).first;
          expect(proxima.andar, andar);

          var entrou = false;
          controller.entrarSalaComConteudo(proxima).then((_) => entrou = true);
          async.elapse(const Duration(milliseconds: 600));
          expect(entrou, isTrue);

          if (andar < 6) {
            expect(fonte.chamadasChefe, isEmpty);
          } else {
            expect(fonte.chamadasChefe, hasLength(1));
          }
        }

        final partidaChefe = container.read(partidaProvider)!;
        expect(partidaChefe.salaAtual?.tipo, TipoSala.chefe);
        expect(partidaChefe.chefe, isNotNull);
        expect(partidaChefe.chefe!.monstro.nome, 'Arquivista das Cinzas');
        expect(controller.combateAtual?.monstro.ehChefe, isTrue);
        expect(
          controller.combateAtual?.monstro.conteudo.nome,
          'Arquivista das Cinzas',
        );
        expect(fonte.chamadasChefe, hasLength(1));
      });
    });

    test('Partida materializada com monstros, eventos e chefe sobrevive a toJson/fromJson', () async {
      final fonte = FonteFalsa();
      final container = ProviderContainer(
        overrides: [
          fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
          fonteLocalProvider.overrideWithValue(criarLocal()),
          fonteConteudoProvider.overrideWithValue(fonte),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(partidaProvider.notifier);
      controller.novaPartida(42);
      await controller.prepararAndarInicial();

      for (var andar = 1; andar <= 8; andar++) {
        final atual = container.read(partidaProvider)!;
        final alcancaveis = salasAlcancaveis(atual.mapa, atual.salaAtual);
        final preferida = alcancaveis.firstWhere(
          (s) => s.tipo == TipoSala.evento,
          orElse: () => alcancaveis.first,
        );
        await controller.entrarSalaComConteudo(preferida);
      }

      final partidaOriginal = container.read(partidaProvider)!;
      expect(partidaOriginal.chefe, isNotNull);
      expect(partidaOriginal.mapa.salas.any((s) => s.monstro != null), isTrue);

      final restaurada = Partida.fromJson(partidaOriginal.toJson());
      expect(restaurada, equals(partidaOriginal));
      expect(restaurada.chefe, equals(partidaOriginal.chefe));
      expect(restaurada.mapa, equals(partidaOriginal.mapa));
    });
  });
}
