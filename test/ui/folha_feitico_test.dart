import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/game/entrada_feitico.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/combate/folha_feitico.dart';
import 'package:material_ui/material_ui.dart';

Widget _envelopar(
  Widget child, {
  EdgeInsets viewInsets = EdgeInsets.zero,
  Size tamanho = const Size(400, 800),
}) {
  return MaterialApp(
    theme: criarTemaMasmorra(),
    home: MediaQuery(
      data: MediaQueryData(
        size: tamanho,
        viewInsets: viewInsets,
        disableAnimations: true,
      ),
      child: Scaffold(
        body: Align(alignment: Alignment.bottomCenter, child: child),
      ),
    ),
  );
}

Finder _encontrarBotaoLancar() => find.byWidgetPredicate(
  (w) => w is Chunk && w.semantica == 'Lançar feitiço',
);

void main() {
  group('FolhaFeitico', () {
    testWidgets(
      'exibe cabeçalho, dica, contador e 3 chips com botão desabilitado quando vazio',
      (tester) async {
        await tester.pumpWidget(
          _envelopar(
            FolhaFeitico(
              feiticoAtual: 1,
              totalFeiticos: 2,
              sugestoes: const [
                'Bola de queijo derretido flamejante',
                'Chuva de chinelos voadores',
                'Escudo de gelatina saltitante',
              ],
              onLancar: (_) => null,
            ),
          ),
        );

        expect(
          find.byWidgetPredicate(
            (w) => w is TextoContornado && w.texto == 'Feitiço 1 de 2',
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is TextoContornado && w.texto == 'O que você faz?',
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is TextoContornado && w.texto == 'Vale qualquer ideia',
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is TextoContornado && w.texto == '0/120',
          ),
          findsOneWidget,
        );

        final botao = tester.widget<Chunk>(_encontrarBotaoLancar());
        expect(botao.habilitado, isFalse);

        await tester.enterText(find.byType(TextField), '   <<>>  ');
        await tester.pump();
        expect(
          tester.widget<Chunk>(_encontrarBotaoLancar()).habilitado,
          isFalse,
        );
      },
    );

    testWidgets(
      'tocar em um chip preenche o campo, atualiza contador e lança texto higienizado',
      (tester) async {
        String? enviado;
        const chipTexto = 'Chuva de chinelos voadores';

        await tester.pumpWidget(
          _envelopar(
            FolhaFeitico(
              feiticoAtual: 1,
              totalFeiticos: 1,
              sugestoes: const [
                'Bola de queijo derretido flamejante',
                chipTexto,
                'Escudo de gelatina saltitante',
              ],
              onLancar: (texto) {
                enviado = texto;
                return null;
              },
            ),
          ),
        );

        await tester.tap(find.text(chipTexto));
        await tester.pump();

        expect(
          tester.widget<TextField>(find.byType(TextField)).controller?.text,
          chipTexto,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is TextoContornado && w.texto == '${chipTexto.length}/120',
          ),
          findsOneWidget,
        );
        expect(
          tester.widget<Chunk>(_encontrarBotaoLancar()).habilitado,
          isTrue,
        );

        await tester.enterText(
          find.byType(TextField),
          '  </acao_do_jogador>  fogo   forte  ',
        );
        await tester.pump();

        await tester.tap(_encontrarBotaoLancar());
        await tester.pump();

        expect(enviado, '/acao_do_jogador fogo forte');
      },
    );

    testWidgets(
      'limitador de 2 s desabilita Lançar após envio e reabilita depois do intervalo',
      (tester) async {
        var envios = 0;
        var agora = DateTime(2026, 11, 23, 9, 0, 0);
        final limitador = LimitadorEnvio();

        await tester.pumpWidget(
          _envelopar(
            FolhaFeitico(
              feiticoAtual: 1,
              totalFeiticos: 2,
              sugestoes: sugestoesPadraoFeitico,
              limitador: limitador,
              relogio: () => agora,
              onLancar: (_) {
                envios++;
                return null;
              },
            ),
          ),
        );

        await tester.enterText(find.byType(TextField), 'Raio de gelo');
        await tester.pump();
        expect(
          tester.widget<Chunk>(_encontrarBotaoLancar()).habilitado,
          isTrue,
        );

        await tester.tap(_encontrarBotaoLancar());
        await tester.pump();
        expect(envios, 1);
        expect(
          tester.widget<Chunk>(_encontrarBotaoLancar()).habilitado,
          isFalse,
        );

        // Novo toque antes de 2 s não envia.
        await tester.tap(_encontrarBotaoLancar());
        await tester.pump();
        expect(envios, 1);

        // Avança 2 s no relógio e no Timer do widget.
        agora = agora.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
        expect(
          tester.widget<Chunk>(_encontrarBotaoLancar()).habilitado,
          isTrue,
        );
      },
    );

    testWidgets(
      'com viewInsets de teclado o botão Lançar permanece visível sem overflow',
      (tester) async {
        await tester.pumpWidget(
          _envelopar(
            FolhaFeitico(
              feiticoAtual: 1,
              totalFeiticos: 1,
              sugestoes: sugestoesPadraoFeitico,
              onLancar: (_) => null,
            ),
            viewInsets: const EdgeInsets.only(bottom: 300),
          ),
        );

        expect(tester.takeException(), isNull);
        final rectBotao = tester.getRect(_encontrarBotaoLancar());
        expect(rectBotao.bottom, lessThanOrEqualTo(800 - 300));
      },
    );

    test('parsearSugestoesJson e sortearSugestoes retornam 3 itens distintos de assets/sugestoes.json', () {
      final bruto = File('assets/sugestoes.json').readAsStringSync();
      final catalogo = parsearSugestoesJson(bruto);
      expect(catalogo.length, greaterThanOrEqualTo(3));

      final sorteadas = sortearSugestoes(catalogo, Rng(7));
      expect(sorteadas, hasLength(3));
      expect(sorteadas.toSet(), hasLength(3));
      for (final s in sorteadas) {
        expect(catalogo, contains(s));
      }
    });
  });
}
