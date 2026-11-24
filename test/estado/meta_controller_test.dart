import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/colecao.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';

void main() {
  group('MetaController bestiário', () {
    test('registrarVista adiciona espécie vista sem duplicar', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final meta = container.read(metaProvider.notifier);
      meta.registrarVista('Golem de Pudim');
      meta.registrarVista('Golem de Pudim');

      expect(container.read(metaProvider).especiesVistas, {'Golem de Pudim'});
      expect(container.read(metaProvider).especiesDomadas, isEmpty);
    });

    test('registrarDomada marca como domada e também como vista', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final meta = container.read(metaProvider.notifier);
      final marcos = meta.registrarDomada('Brasinha');

      expect(marcos, isEmpty);
      expect(container.read(metaProvider).especiesDomadas, {'Brasinha'});
      expect(container.read(metaProvider).especiesVistas, {'Brasinha'});
    });

    test('registrarDomada credita ouro na meta ao atingir marco', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final meta = container.read(metaProvider.notifier);
      expect(meta.registrarDomada('A'), isEmpty);
      expect(meta.registrarDomada('B'), isEmpty);
      final marcos = meta.registrarDomada('C');

      expect(marcos, const [MarcoColecao(domadas: 3, ouro: 25)]);
      expect(container.read(metaProvider).ouro, 25);
      expect(meta.registrarDomada('C'), isEmpty);
      expect(container.read(metaProvider).ouro, 25);
    });

    test(
      'PartidaController registra inicial em novaPartida e inimigo ao entrar em combate',
      () async {
        final json = File('assets/fallback.json').readAsStringSync();
        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(json),
            fonteLocalProvider.overrideWithValue(FonteLocal(json, Rng(11))),
            fonteConteudoProvider.overrideWithValue(FonteLocal(json, Rng(11))),
          ],
        );
        addTearDown(container.dispose);

        final controller = container.read(partidaProvider.notifier);
        final partida = controller.novaPartida(11, inicial: Elemento.gelo);

        expect(container.read(metaProvider).especiesDomadas, {
          inicialGelo.nome,
        });
        expect(container.read(metaProvider).especiesVistas, {inicialGelo.nome});

        final sala1 = salasAlcancaveis(partida.mapa, null).first;
        await controller.entrarSalaComConteudo(sala1);

        final inimigo = controller.combateAtual?.monstro.conteudo.nome;
        if (inimigo != null) {
          expect(container.read(metaProvider).especiesVistas, contains(inimigo));
        }
      },
    );
  });
}
