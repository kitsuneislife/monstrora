import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/servicos/voz.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/telas/combate/tela_combate.dart';
import 'package:masmorra_viva/ui/telas/mapa/tela_mapa.dart';
import 'package:material_ui/material_ui.dart';

class _MotorTtsFalso implements MotorTts {
  _MotorTtsFalso({
    this.disponivel = true,
    this.erroAoVerificarIdioma,
    this.erroAoFalar,
    this.erroAoParar,
  });

  bool disponivel;
  Object? erroAoVerificarIdioma;
  Object? erroAoFalar;
  Object? erroAoParar;

  final List<String> idiomasVerificados = [];
  final List<String> idiomasDefinidos = [];
  final List<double> tonsDefinidos = [];
  final List<double> velocidadesDefinidas = [];
  final List<String> falas = [];
  int chamadasParar = 0;

  @override
  Future<bool> idiomaDisponivel(String idioma) async {
    idiomasVerificados.add(idioma);
    if (erroAoVerificarIdioma != null) {
      throw erroAoVerificarIdioma!;
    }
    return disponivel;
  }

  @override
  Future<void> definirIdioma(String idioma) async {
    idiomasDefinidos.add(idioma);
  }

  @override
  Future<void> definirTom(double tom) async {
    tonsDefinidos.add(tom);
  }

  @override
  Future<void> definirVelocidade(double velocidade) async {
    velocidadesDefinidas.add(velocidade);
  }

  @override
  Future<void> falar(String texto) async {
    if (erroAoFalar != null) {
      throw erroAoFalar!;
    }
    falas.add(texto);
  }

  @override
  Future<void> parar() async {
    chamadasParar++;
    if (erroAoParar != null) {
      throw erroAoParar!;
    }
  }
}

void main() {
  group('Voz', () {
    test(
      'configura pt-BR, tom grave, velocidade menor e fala texto aparado',
      () async {
        final motor = _MotorTtsFalso();
        final voz = Voz(estaHabilitada: () => true, motor: motor);

        await voz.falar('  Prepare-se para cair!  ');

        expect(motor.idiomasVerificados, ['pt-BR']);
        expect(motor.idiomasDefinidos, ['pt-BR']);
        expect(motor.tonsDefinidos, hasLength(1));
        expect(motor.tonsDefinidos.single, lessThan(1.0));
        expect(motor.velocidadesDefinidas, hasLength(1));
        expect(motor.velocidadesDefinidas.single, lessThan(0.5));
        expect(motor.chamadasParar, 1);
        expect(motor.falas, ['Prepare-se para cair!']);
      },
    );

    test('nao inicializa nem fala quando desabilitada', () async {
      var habilitada = false;
      final motor = _MotorTtsFalso();
      final voz = Voz(estaHabilitada: () => habilitada, motor: motor);

      await voz.falar('Você não passará!');

      expect(motor.idiomasVerificados, isEmpty);
      expect(motor.falas, isEmpty);

      habilitada = true;
      await voz.falar('Agora sim!');
      expect(motor.falas, ['Agora sim!']);

      habilitada = false;
      await voz.falar('Silenciada novamente.');
      expect(motor.falas, ['Agora sim!']);
    });

    test('ignora texto vazio ou apenas espaços', () async {
      final motor = _MotorTtsFalso();
      final voz = Voz(estaHabilitada: () => true, motor: motor);

      await voz.falar('');
      await voz.falar('   \n\t  ');

      expect(motor.idiomasVerificados, isEmpty);
      expect(motor.falas, isEmpty);
      expect(motor.chamadasParar, 0);
    });

    test('parar chama stop no motor', () async {
      final motor = _MotorTtsFalso();
      final voz = Voz(estaHabilitada: () => true, motor: motor);

      await voz.parar();

      expect(motor.chamadasParar, 1);
    });

    test(
      'nao fala e nao lanca excecao quando pt-BR esta indisponivel',
      () async {
        final motor = _MotorTtsFalso(disponivel: false);
        final voz = Voz(estaHabilitada: () => true, motor: motor);

        await expectLater(voz.falar('Saudação do chefe'), completes);

        expect(motor.idiomasVerificados, ['pt-BR']);
        expect(motor.idiomasDefinidos, isEmpty);
        expect(motor.falas, isEmpty);

        await voz.falar('Segunda tentativa');
        expect(motor.idiomasVerificados, ['pt-BR']);
        expect(motor.falas, isEmpty);
      },
    );

    test(
      'falha silenciosamente em PlatformException e MissingPluginException',
      () async {
        final motorErroInit = _MotorTtsFalso(
          erroAoVerificarIdioma: MissingPluginException('sem plugin'),
        );
        final vozErroInit = Voz(
          estaHabilitada: () => true,
          motor: motorErroInit,
        );

        await expectLater(vozErroInit.falar('Fala 1'), completes);
        expect(motorErroInit.falas, isEmpty);

        final motorErroFala = _MotorTtsFalso(
          erroAoFalar: PlatformException(code: 'tts_erro'),
        );
        final vozErroFala = Voz(
          estaHabilitada: () => true,
          motor: motorErroFala,
        );

        await expectLater(vozErroFala.falar('Fala 2'), completes);

        final motorErroParar = _MotorTtsFalso(
          erroAoParar: MissingPluginException('sem stop'),
        );
        final vozErroParar = Voz(
          estaHabilitada: () => true,
          motor: motorErroParar,
        );

        await expectLater(vozErroParar.parar(), completes);
        expect(motorErroParar.chamadasParar, 1);
      },
    );

    test('vozProvider respeita o toggle em configProvider', () async {
      final motor = _MotorTtsFalso();
      final container = ProviderContainer(
        overrides: [
          vozProvider.overrideWith(
            (ref) => Voz(
              estaHabilitada: () => ref.read(configProvider).voz,
              motor: motor,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final voz = container.read(vozProvider);
      await voz.falar('Entrada do chefe');
      expect(motor.falas, ['Entrada do chefe']);

      container.read(configProvider.notifier).definirVoz(false);
      await voz.falar('Fala bloqueada');
      expect(motor.falas, ['Entrada do chefe']);

      container.read(configProvider.notifier).definirVoz(true);
      await voz.falar('Fala liberada');
      expect(motor.falas, ['Entrada do chefe', 'Fala liberada']);
    });

    test('vozProvider padrao nao quebra em ambiente sem plugin', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final voz = container.read(vozProvider);
      await expectLater(voz.falar('Teste sem plugin'), completes);
      await expectLater(voz.parar(), completes);
    });
  });

  group('Voz na TelaCombate', () {
    late String fallbackJson;

    setUpAll(() {
      fallbackJson = File('assets/fallback.json').readAsStringSync();
    });

    Future<void> avancarAteChefe(
      ProviderContainer container, {
      int semente = 42,
    }) async {
      final controller = container.read(partidaProvider.notifier);
      controller.novaPartida(semente);

      while (true) {
        final atual = container.read(partidaProvider)!;
        if (atual.salaAtualAndar == Regras.andarChefe) {
          break;
        }
        final proxima = salasAlcancaveis(atual.mapa, atual.salaAtual).first;
        await controller.entrarSalaComConteudo(proxima);
        if (proxima.andar < Regras.andarChefe) {
          controller.resolverSala();
        }
      }
    }

    testWidgets('nao fala em monstro comum', (tester) async {
      tester.view.physicalSize = const Size(450, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final motorComum = _MotorTtsFalso();
      final containerComum = ProviderContainer(
        overrides: [
          fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
          vozProvider.overrideWith(
            (ref) => Voz(
              estaHabilitada: () => ref.read(configProvider).voz,
              motor: motorComum,
            ),
          ),
        ],
      );
      addTearDown(containerComum.dispose);
      containerComum.read(partidaProvider.notifier).iniciarCombateFixo();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: containerComum,
          child: MaterialApp(
            theme: criarTemaMasmorra(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: const TelaCombate(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(motorComum.falas, isEmpty);
    });

    testWidgets(
      'fala entrada, troca de fase e derrota do chefe e para ao sair',
      (tester) async {
        tester.view.physicalSize = const Size(450, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final motorChefe = _MotorTtsFalso();
        final containerChefe = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(42)),
            ),
            fonteConteudoProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(42)),
            ),
            vozProvider.overrideWith(
              (ref) => Voz(
                estaHabilitada: () => ref.read(configProvider).voz,
                motor: motorChefe,
              ),
            ),
          ],
        );
        addTearDown(containerChefe.dispose);
        containerChefe
            .read(configProvider.notifier)
            .definirReduzirMovimento(true);
        containerChefe
            .read(metaProvider.notifier)
            .definirMeta(
              const Meta(
                niveisMelhorias: {
                  Melhoria.coracaoDePedra: 20,
                  Melhoria.bracoForte: 10,
                  Melhoria.peleGrossa: 10,
                },
              ),
            );

        await avancarAteChefe(containerChefe);
        final chefe = containerChefe.read(partidaProvider)!.chefe!;
        final controller = containerChefe.read(partidaProvider.notifier);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: containerChefe,
            child: MaterialApp(
              theme: criarTemaMasmorra(),
              initialRoute: Rotas.mapa,
              onGenerateRoute: gerarRota,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: child!,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        unawaited(
          Navigator.of(tester.element(find.byType(TelaMapa)))
              .pushNamed(Rotas.combate),
        );
        await tester.pumpAndSettle();

        expect(motorChefe.falas, [chefe.monstro.falaEntrada.trim()]);

        final botaoAtacar = find.byWidgetPredicate(
          (w) => w is Chunk && w.semantica == 'Investida',
        );
        var passos = 0;
        while (controller.combateAtual?.resultado ==
                ResultadoCombate.emAndamento &&
            passos < 40) {
          passos++;
          await tester.ensureVisible(botaoAtacar);
          await tester.tap(botaoAtacar);
          await tester.pumpAndSettle();
        }

        expect(controller.combateAtual?.resultado, ResultadoCombate.vitoria);
        expect(motorChefe.falas, contains(chefe.falasFases[1].trim()));
        expect(motorChefe.falas, contains(chefe.falasFases[2].trim()));
        expect(motorChefe.falas, contains(chefe.monstro.falaDerrota.trim()));

        final paradasAntesDeSair = motorChefe.chamadasParar;
        final botaoContinuar = find.byWidgetPredicate(
          (w) => w is Chunk && w.semantica == 'Continuar',
        );
        await tester.ensureVisible(botaoContinuar);
        await tester.tap(botaoContinuar);
        await tester.pumpAndSettle();

        expect(motorChefe.chamadasParar, greaterThan(paradasAntesDeSair));
      },
    );
  });
}
