import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/musica_rotas.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/servicos/musica.dart';

class _CanalFalso implements ReprodutorMusica {
  bool falhar = false;
  bool travar = false;
  int inicios = 0;
  String? tocando;
  double volume = 0;
  int descartes = 0;

  @override
  Future<void> tocarEmLoop(String caminhoAsset, double volume) async {
    inicios++;
    if (falhar) throw StateError('autoplay bloqueado');
    // Como o `AudioContext.resume()` suspenso: a promessa nunca resolve.
    if (travar) return Completer<void>().future;
    tocando = caminhoAsset;
    this.volume = volume;
  }

  @override
  Future<void> definirVolume(double volume) async => this.volume = volume;

  @override
  Future<void> parar() async {
    tocando = null;
    volume = 0;
  }

  @override
  Future<void> descartar() async => descartes++;
}

void main() {
  late _CanalFalso a;
  late _CanalFalso b;
  late bool habilitada;

  Musica criar() => Musica(
    estaHabilitada: () => habilitada,
    canais: [a, b],
    duracaoTransicao: const Duration(milliseconds: 500),
  );

  setUp(() {
    a = _CanalFalso();
    b = _CanalFalso();
    habilitada = true;
  });

  group('Musica', () {
    test('cruza as faixas: a nova sobe e a antiga para no fim', () {
      fakeAsync((async) {
        final musica = criar()..tocar(Trilha.menu);
        async.elapse(const Duration(milliseconds: 600));
        expect(b.tocando, Trilha.menu.caminhoAsset);
        expect(b.volume, closeTo(musica.volumeMaximo, 1e-9));

        musica.tocar(Trilha.batalha);
        async.elapse(const Duration(milliseconds: 250));
        expect(a.tocando, Trilha.batalha.caminhoAsset);
        expect(a.volume, greaterThan(0));
        expect(b.volume, greaterThan(0), reason: 'a antiga ainda some');

        async.elapse(const Duration(milliseconds: 400));
        expect(a.volume, closeTo(musica.volumeMaximo, 1e-9));
        expect(b.tocando, isNull);
        expect(musica.tocando, Trilha.batalha);
      });
    });

    test('pedir a faixa que já toca não reinicia nada', () {
      fakeAsync((async) {
        final musica = criar()..tocar(Trilha.exploracao);
        async.elapse(const Duration(seconds: 1));
        musica.tocar(Trilha.exploracao);
        async.elapse(const Duration(seconds: 1));
        expect(b.tocando, Trilha.exploracao.caminhoAsset);
        expect(a.tocando, isNull);
      });
    });

    test('trocas rápidas terminam na última faixa pedida', () {
      fakeAsync((async) {
        criar()
          ..tocar(Trilha.menu)
          ..tocar(Trilha.batalha)
          ..tocar(Trilha.chefe);
        async.elapse(const Duration(seconds: 2));
        final soando = [a, b].where((c) => c.tocando != null).toList();
        expect(soando, hasLength(1));
        expect(soando.single.tocando, Trilha.chefe.caminhoAsset);
      });
    });

    test('desligada fica em silêncio e religar retoma a faixa', () {
      fakeAsync((async) {
        habilitada = false;
        final musica = criar()..tocar(Trilha.menu);
        async.elapse(const Duration(seconds: 1));
        expect([a.tocando, b.tocando], [null, null]);

        habilitada = true;
        musica.retomar();
        async.elapse(const Duration(seconds: 1));
        expect(musica.tocando, Trilha.menu);

        habilitada = false;
        musica.retomar();
        async.elapse(const Duration(seconds: 1));
        expect([a.tocando, b.tocando], [null, null]);
        expect(musica.tocando, isNull);
      });
    });

    test('falha de plataforma é engolida e retomar tenta de novo', () {
      fakeAsync((async) {
        a.falhar = true;
        b.falhar = true;
        final musica = criar()..tocar(Trilha.menu);
        async.elapse(const Duration(seconds: 1));
        expect(musica.tocando, isNull);

        b.falhar = false;
        musica.retomar();
        async.elapse(const Duration(seconds: 1));
        expect(musica.tocando, Trilha.menu);
      });
    });

    test('com exigeGesto não toca nem cria canal antes de liberar', () {
      fakeAsync((async) {
        final musica = Musica(
          estaHabilitada: () => habilitada,
          canais: [a, b],
          duracaoTransicao: const Duration(milliseconds: 500),
          exigeGesto: true,
        )..tocar(Trilha.menu);
        async.elapse(const Duration(seconds: 1));
        musica.retomar();
        async.elapse(const Duration(seconds: 1));
        expect(a.inicios + b.inicios, 0);
        expect(musica.tocando, isNull);

        musica.liberar();
        async.elapse(const Duration(seconds: 1));
        expect(musica.tocando, Trilha.menu);
      });
    });

    test('início que nunca resolve não trava a fila', () {
      fakeAsync((async) {
        b.travar = true;
        final musica = Musica(
          estaHabilitada: () => habilitada,
          canais: [a, b],
          duracaoTransicao: const Duration(milliseconds: 500),
          limiteInicio: const Duration(seconds: 4),
        )..tocar(Trilha.menu);
        async.elapse(const Duration(seconds: 5));
        expect(musica.tocando, isNull);

        b.travar = false;
        musica.retomar();
        async.elapse(const Duration(seconds: 1));
        expect(musica.tocando, Trilha.menu);
      });
    });

    test('segundo plano corta na hora e a volta retoma', () {
      fakeAsync((async) {
        final musica = criar()..tocar(Trilha.fogueira);
        async.elapse(const Duration(seconds: 1));
        musica.definirPrimeiroPlano(ativo: false);
        async.flushMicrotasks();
        expect([a.tocando, b.tocando], [null, null]);

        musica.definirPrimeiroPlano(ativo: true);
        async.elapse(const Duration(seconds: 1));
        expect(musica.tocando, Trilha.fogueira);
      });
    });

    test('descartar libera os dois canais', () {
      fakeAsync((async) {
        criar().descartar();
        async.flushMicrotasks();
        expect([a.descartes, b.descartes], [1, 1]);
      });
    });
  });

  group('trilhaDaRota', () {
    test('mapeia telas para faixas e o chefe para o tema próprio', () {
      expect(trilhaDaRota(Rotas.inicio), Trilha.menu);
      expect(trilhaDaRota(Rotas.taverna), Trilha.menu);
      expect(trilhaDaRota(Rotas.mapa), Trilha.exploracao);
      expect(trilhaDaRota(Rotas.evento), Trilha.exploracao);
      expect(trilhaDaRota(Rotas.fogueira), Trilha.fogueira);
      expect(
        trilhaDaRota(Rotas.combate, salaAtual: TipoSala.elite),
        Trilha.batalha,
      );
      expect(
        trilhaDaRota(Rotas.combate, salaAtual: TipoSala.chefe),
        Trilha.chefe,
      );
      expect(trilhaDaRota(null), isNull, reason: 'diálogos mantêm a faixa');
    });
  });
}
