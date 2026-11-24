import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/servicos/sons.dart';
import 'package:masmorra_viva/servicos/vibracao.dart';
import 'package:masmorra_viva/ui/jogo/revelacao_item.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';

class _ReprodutorFalso implements ReprodutorSom {
  _ReprodutorFalso({this.erroAoPrecarregar, this.erroAoTocar});

  final Object? erroAoPrecarregar;
  final Object? erroAoTocar;

  final List<String> precarregados = <String>[];
  final List<String> tocados = <String>[];
  int paradas = 0;
  int descartes = 0;

  @override
  Future<void> precarregar(String caminhoAsset) async {
    if (erroAoPrecarregar != null) {
      throw erroAoPrecarregar!;
    }
    precarregados.add(caminhoAsset);
  }

  @override
  Future<void> parar() async {
    paradas++;
  }

  @override
  Future<void> tocar(String caminhoAsset) async {
    if (erroAoTocar != null) {
      throw erroAoTocar!;
    }
    tocados.add(caminhoAsset);
  }

  @override
  Future<void> descartar() async {
    descartes++;
  }
}

void main() {
  group('Sons', () {
    test('reproduz todos os 7 EfeitoSonoro em round-robin pelo pool', () async {
      final pool = List.generate(4, (_) => _ReprodutorFalso());
      final sons = Sons(estaHabilitada: () => true, pool: pool);

      for (final efeito in EfeitoSonoro.values) {
        await sons.tocar(efeito);
      }

      expect(EfeitoSonoro.values, hasLength(7));
      expect(pool[0].tocados, [
        EfeitoSonoro.clique.caminhoAsset,
        EfeitoSonoro.bau.caminhoAsset,
      ]);
      expect(pool[1].tocados, [
        EfeitoSonoro.golpe.caminhoAsset,
        EfeitoSonoro.lendario.caminhoAsset,
      ]);
      expect(pool[2].tocados, [
        EfeitoSonoro.critico.caminhoAsset,
        EfeitoSonoro.derrota.caminhoAsset,
      ]);
      expect(pool[3].tocados, [EfeitoSonoro.moeda.caminhoAsset]);

      final totalPrecarregados = pool.fold<int>(
        0,
        (acc, item) => acc + item.precarregados.length,
      );
      expect(totalPrecarregados, EfeitoSonoro.values.length);

      await sons.descartar();
      for (final reprodutor in pool) {
        expect(reprodutor.descartes, 1);
      }
    });

    test('desligar som no configProvider silencia sonsProvider e religar volta a tocar', () async {
      final pool = List.generate(2, (_) => _ReprodutorFalso());
      final container = ProviderContainer(
        overrides: [
          sonsProvider.overrideWith((ref) {
            final sons = Sons(
              estaHabilitada: () => ref.read(configProvider).som,
              pool: pool,
            );
            ref.onDispose(() => unawaited(sons.descartar()));
            return sons;
          }),
        ],
      );
      addTearDown(container.dispose);

      final sons = container.read(sonsProvider);
      await sons.tocar(EfeitoSonoro.clique);
      expect(pool[0].tocados, [EfeitoSonoro.clique.caminhoAsset]);

      container.read(configProvider.notifier).definirSom(false);
      await sons.tocar(EfeitoSonoro.golpe);
      expect(pool[1].tocados, isEmpty);

      container.read(configProvider.notifier).definirSom(true);
      await sons.tocar(EfeitoSonoro.golpe);
      expect(pool[1].tocados, [EfeitoSonoro.golpe.caminhoAsset]);
    });

    test(
      'ignora silenciosamente MissingPluginException e PlatformException',
      () async {
        final pool = [
          _ReprodutorFalso(
            erroAoPrecarregar: MissingPluginException('sem plugin'),
            erroAoTocar: MissingPluginException('sem plugin'),
          ),
          _ReprodutorFalso(erroAoTocar: PlatformException(code: 'audio_erro')),
        ];
        final sons = Sons(estaHabilitada: () => true, pool: pool);

        await expectLater(sons.tocar(EfeitoSonoro.clique), completes);
        await expectLater(sons.tocar(EfeitoSonoro.critico), completes);
        await expectLater(sons.descartar(), completes);
      },
    );
  });

  group('Vibracao', () {
    test(
      'desligar vibracao no configProvider silencia leve() e forte()',
      () async {
        var leves = 0;
        var fortes = 0;
        final container = ProviderContainer(
          overrides: [
            vibracaoProvider.overrideWith(
              (ref) => Vibracao(
                estaHabilitada: () => ref.read(configProvider).vibracao,
                leveFn: () async => leves++,
                forteFn: () async => fortes++,
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        final vibracao = container.read(vibracaoProvider);
        await vibracao.leve();
        await vibracao.forte();
        expect(leves, 1);
        expect(fortes, 1);

        container.read(configProvider.notifier).definirVibracao(false);
        await vibracao.leve();
        await vibracao.forte();
        expect(leves, 1);
        expect(fortes, 1);

        container.read(configProvider.notifier).definirVibracao(true);
        await vibracao.leve();
        expect(leves, 2);
      },
    );

    test(
      'ignora silenciosamente MissingPluginException e PlatformException',
      () async {
        final vibracao = Vibracao(
          estaHabilitada: () => true,
          leveFn: () async => throw MissingPluginException('sem haptico'),
          forteFn: () async => throw PlatformException(code: 'haptico_erro'),
        );

        await expectLater(vibracao.leve(), completes);
        await expectLater(vibracao.forte(), completes);
      },
    );
  });

  group('Integração de UI', () {
    testWidgets('Chunk dispara EfeitoSonoro.clique via sonsProvider ao tocar', (
      tester,
    ) async {
      final pool = [_ReprodutorFalso()];
      final container = ProviderContainer(
        overrides: [
          sonsProvider.overrideWith((ref) {
            final sons = Sons(
              estaHabilitada: () => ref.read(configProvider).som,
              pool: pool,
            );
            ref.onDispose(() => unawaited(sons.descartar()));
            return sons;
          }),
        ],
      );
      addTearDown(container.dispose);

      var toques = 0;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: Chunk(
                matiz: Matizes.sky,
                onTap: () => toques++,
                child: const Text('Atacar'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(Chunk));
      await tester.pumpAndSettle();

      expect(toques, 1);
      expect(pool.single.tocados, [EfeitoSonoro.clique.caminhoAsset]);
    });

    testWidgets(
      'RevelacaoItem dispara bau para comum e lendario para lendario',
      (tester) async {
        final pool = [_ReprodutorFalso()];
        final container = ProviderContainer(
          overrides: [
            sonsProvider.overrideWith((ref) {
              final sons = Sons(
                estaHabilitada: () => ref.read(configProvider).som,
                pool: pool,
              );
              ref.onDispose(() => unawaited(sons.descartar()));
              return sons;
            }),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const Directionality(
              textDirection: TextDirection.ltr,
              child: MediaQuery(
                data: MediaQueryData(disableAnimations: true),
                child: Center(
                  child: RevelacaoItem(
                    raridade: Raridade.comum,
                    filho: Text('Adaga'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(pool.single.tocados, [EfeitoSonoro.bau.caminhoAsset]);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const Directionality(
              textDirection: TextDirection.ltr,
              child: MediaQuery(
                data: MediaQueryData(disableAnimations: true),
                child: Center(
                  child: RevelacaoItem(
                    raridade: Raridade.lendario,
                    filho: Text('Lâmina Solar'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(pool.single.tocados, [
          EfeitoSonoro.bau.caminhoAsset,
          EfeitoSonoro.lendario.caminhoAsset,
        ]);
      },
    );
  });
}
