import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/recursos.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/feitico.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/jogo/texto_maquina.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/telas/combate/resultado_feitico.dart';
import 'package:masmorra_viva/ui/telas/combate/tela_combate.dart';
import 'package:material_ui/material_ui.dart';

import '../ia/fonte_falsa.dart';

void main() {
  late String fallbackJson;

  setUpAll(() {
    fallbackJson = File('assets/fallback.json').readAsStringSync();
  });

  setUp(rootBundle.clear);

  ProviderContainer criarContainer({
    required FonteFalsa fonteFalsa,
    Meta? meta,
  }) {
    final container = ProviderContainer(
      overrides: [
        recursosProvider.overrideWithValue(const Recursos(feiticoLivre: true)),
        fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
        fonteLocalProvider.overrideWithValue(FonteLocal(fallbackJson, Rng(42))),
        fonteConteudoProvider.overrideWithValue(fonteFalsa),
      ],
    );
    addTearDown(container.dispose);
    if (meta != null) {
      container.read(metaProvider.notifier).definirMeta(meta);
    }
    return container;
  }

  Finder encontrarChunk(String semantica) {
    return find.byWidgetPredicate(
      (widget) => widget is Chunk && widget.semantica == semantica,
    );
  }

  Future<void> montarMapaComCombate(
    WidgetTester tester, {
    required ProviderContainer container,
  }) async {
    tester.view.physicalSize = const Size(450, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: criarTemaMasmorra(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Mapa teste'),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TelaCombate(),
                        ),
                      );
                    },
                    child: const Text('Entrar no combate'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Entrar no combate'));
    await tester.pump();
    await tester.pump(Tempos.pop);
  }

  Future<void> lancarNaFolha(WidgetTester tester, String texto) async {
    await tester.enterText(find.byType(TextField), texto);
    await tester.pump();
    final botaoLancar = encontrarChunk('Lançar feitiço');
    await tester.ensureVisible(botaoLancar);
    await tester.tap(botaoLancar);
    await tester.pump();
    await tester.pump(Tempos.dadoMinimo + Tempos.toque);
  }

  testWidgets('mostra 1 de 1 e após uso cai para 0 de 1 desabilitado', (
    WidgetTester tester,
  ) async {
    final fonteFalsa = FonteFalsa(
      atraso: Duration.zero,
      aoJulgarFeitico: (_) async => const Veredito(
        interpretacao: 'Chama rápida',
        efeito: EfeitoFeitico.dano,
        elemento: Elemento.fogo,
        potencia: Potencia.fraca,
        criatividade: 2,
        narracao: 'Uma faísca atinge o monstro.',
      ),
    );
    final container = criarContainer(fonteFalsa: fonteFalsa);
    container.read(partidaProvider.notifier).iniciarCombateFixo(andar: 2);

    await montarMapaComCombate(tester, container: container);

    final botaoInicial = encontrarChunk('Feitiço Livre · 1 de 1');
    expect(botaoInicial, findsOneWidget);
    expect(tester.widget<Chunk>(botaoInicial).habilitado, isTrue);

    await tester.ensureVisible(botaoInicial);
    await tester.tap(botaoInicial);
    await tester.pump();
    await tester.pump(Tempos.pop);

    await lancarNaFolha(tester, 'lanço uma chama');
    expect(find.byType(ResultadoFeiticoView), findsOneWidget);

    final continuar = encontrarChunk('Continuar');
    await tester.ensureVisible(continuar);
    await tester.tap(continuar);
    await tester.pump();
    await tester.pump(Tempos.numeroSobe);

    final botaoEsgotado = encontrarChunk('Feitiço Livre · 0 de 1');
    expect(botaoEsgotado, findsOneWidget);
    expect(tester.widget<Chunk>(botaoEsgotado).habilitado, isFalse);
  });

  testWidgets(
    'mostra 2 de 2 com Segunda Faísca e mantém botão ativo após o primeiro feitiço',
    (WidgetTester tester) async {
      final fonteFalsa = FonteFalsa(
        atraso: Duration.zero,
        aoJulgarFeitico: (_) async => const Veredito(
          interpretacao: 'Muralha arcana',
          efeito: EfeitoFeitico.escudo,
          elemento: Elemento.luz,
          potencia: Potencia.media,
          criatividade: 2,
          narracao: 'Um escudo brilhante envolve você.',
        ),
      );
      final container = criarContainer(
        fonteFalsa: fonteFalsa,
        meta: const Meta(niveisMelhorias: {Melhoria.segundaFaisca: 1}),
      );
      container.read(partidaProvider.notifier).iniciarCombateFixo(andar: 2);

      await montarMapaComCombate(tester, container: container);

      final botaoDois = encontrarChunk('Feitiço Livre · 2 de 2');
      expect(botaoDois, findsOneWidget);
      expect(tester.widget<Chunk>(botaoDois).habilitado, isTrue);

      await tester.ensureVisible(botaoDois);
      await tester.tap(botaoDois);
      await tester.pump();
      await tester.pump(Tempos.pop);

      await lancarNaFolha(tester, 'ergo um escudo');

      final continuar = encontrarChunk('Continuar');
      await tester.ensureVisible(continuar);
      await tester.tap(continuar);
      await tester.pump();
      await tester.pump(Tempos.numeroSobe);

      final botaoUm = encontrarChunk('Feitiço Livre · 1 de 2');
      expect(botaoUm, findsOneWidget);
      expect(tester.widget<Chunk>(botaoUm).habilitado, isTrue);
    },
  );

  testWidgets(
    'fuga bem-sucedida volta ao mapa sem diálogo de fim e sem ouro de combate',
    (WidgetTester tester) async {
      final fonteFalsa = FonteFalsa(
        atraso: Duration.zero,
        aoJulgarFeitico: (_) async => const Veredito(
          interpretacao: 'Teleporte ligeiro',
          efeito: EfeitoFeitico.fugir,
          elemento: Elemento.sombra,
          potencia: Potencia.media,
          criatividade: 3,
          narracao: 'Você atravessa uma fresta e escapa.',
        ),
      );
      final container = criarContainer(fonteFalsa: fonteFalsa);
      final controller = container.read(partidaProvider.notifier);
      final partida = controller.novaPartida(42);
      controller.entrarSala(salasAlcancaveis(partida.mapa, null).first);

      await montarMapaComCombate(tester, container: container);

      final botaoFeitico = encontrarChunk('Feitiço Livre · 1 de 1');
      await tester.ensureVisible(botaoFeitico);
      await tester.tap(botaoFeitico);
      await tester.pump();
      await tester.pump(Tempos.pop);

      await lancarNaFolha(tester, 'fujo pela porta');
      expect(find.byType(ResultadoFeiticoView), findsOneWidget);

      final continuar = encontrarChunk('Continuar');
      await tester.ensureVisible(continuar);
      await tester.tap(continuar);
      await tester.pump();
      await tester.pump(Tempos.pop);

      expect(find.text('Mapa teste'), findsOneWidget);
      expect(find.text('Vitória'), findsNothing);
      expect(find.text('Derrota'), findsNothing);
      expect(container.read(partidaProvider)!.ouroGanho, 0);
      expect(container.read(partidaProvider)!.salaAtual!.resolvida, isTrue);
      expect(controller.combateAtual, isNull);
    },
  );

  testWidgets(
    'fuga no chefe mantém combate aberto e exibe narração de fuga bloqueada',
    (WidgetTester tester) async {
      final fonteFalsa = FonteFalsa(
        atraso: Duration.zero,
        aoJulgarFeitico: (_) async => const Veredito(
          interpretacao: 'Tentativa de fuga',
          efeito: EfeitoFeitico.fugir,
          elemento: Elemento.nenhum,
          potencia: Potencia.media,
          criatividade: 2,
          narracao: 'Você tenta abrir a porta do chefe.',
        ),
      );
      final container = criarContainer(fonteFalsa: fonteFalsa);
      final controller = container.read(partidaProvider.notifier);
      controller.novaPartida(42);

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

      expect(controller.combateAtual!.monstro.ehChefe, isTrue);
      await montarMapaComCombate(tester, container: container);

      final botaoFeitico = encontrarChunk('Feitiço Livre · 1 de 1');
      await tester.ensureVisible(botaoFeitico);
      await tester.tap(botaoFeitico);
      await tester.pump();
      await tester.pump(Tempos.pop);

      await lancarNaFolha(tester, 'quero fugir do chefe');
      expect(find.byType(TextoMaquina), findsOneWidget);
      expect(find.text(narracaoFugaBloqueada), findsOneWidget);

      final continuar = encontrarChunk('Continuar');
      await tester.ensureVisible(continuar);
      await tester.tap(continuar);
      await tester.pump();
      await tester.pump(Tempos.numeroSobe);

      expect(find.byType(TelaCombate), findsOneWidget);
      expect(find.text('Mapa teste'), findsNothing);
      expect(controller.combateAtual!.resultado, ResultadoCombate.emAndamento);
      final botaoEsgotado = encontrarChunk('Feitiço Livre · 0 de 1');
      expect(botaoEsgotado, findsOneWidget);
      expect(tester.widget<Chunk>(botaoEsgotado).habilitado, isFalse);
    },
  );
}
