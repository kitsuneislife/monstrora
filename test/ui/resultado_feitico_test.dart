import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/feitico.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/modelos/status.dart';
import 'package:masmorra_viva/ui/jogo/dado_d20.dart';
import 'package:masmorra_viva/ui/jogo/estrelas.dart';
import 'package:masmorra_viva/ui/jogo/texto_maquina.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/combate/folha_feitico.dart';
import 'package:masmorra_viva/ui/telas/combate/resultado_feitico.dart';
import 'package:material_ui/material_ui.dart';

const ConteudoMonstro _monstroExemplo = ConteudoMonstro(
  nome: 'Goblin Teste',
  descricao: 'Um goblin curioso.',
  personalidade: 'arisco',
  aparencia: AparenciaMonstro(
    corpo: CorpoMonstro.a,
    cor: CorMonstro.verde,
    olhos: OlhosMonstro.angryRed,
    boca: BocaMonstro.a,
    bracos: BracosMonstro.a,
    pernas: PernasMonstro.a,
  ),
  elemento: Elemento.terra,
  fraqueza: Elemento.fogo,
  falaEntrada: 'Oi!',
  falaDerrota: 'Tchau!',
);

ResultadoFeitico _criarResultado({
  EfeitoFeitico efeito = EfeitoFeitico.atordoar,
  Potencia potencia = Potencia.forte,
  int valor = 21,
  bool critico = true,
  int criatividade = 4,
  int ouroBonus = 8,
  bool fugaBloqueada = false,
  StatusAtivo? statusAplicado = const StatusAtivo(
    tipo: TipoStatus.atordoado,
    turnosRestantes: 2,
  ),
}) {
  final estado = iniciarCombate(
    heroi: const Heroi.inicial(),
    monstro: criarMonstro(_monstroExemplo, 4),
    andar: 4,
    feiticosRestantes: 0,
  );
  return ResultadoFeitico(
    estado: estado,
    veredito: Veredito(
      interpretacao: 'Piada tão ruim que trava o cérebro',
      efeito: efeito,
      elemento: Elemento.fogo,
      potencia: potencia,
      criatividade: criatividade,
      narracao: 'O goblin congela tentando entender o trocadilho.',
    ),
    efeitoAplicado: fugaBloqueada ? EfeitoFeitico.nada : efeito,
    valor: valor,
    critico: critico,
    ouroBonus: ouroBonus,
    fugaBloqueada: fugaBloqueada,
    statusAplicado: statusAplicado,
    statusNoMonstro: true,
  );
}

Widget _envelopar(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    theme: criarTemaMasmorra(),
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(400, 800),
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('TextoMaquina', () {
    testWidgets(
      'revela progressivamente a 25 ms/letra e toque pula para o fim',
      (tester) async {
        var concluiu = 0;

        await tester.pumpWidget(
          _envelopar(TextoMaquina('Magia!', aoConcluir: () => concluiu++)),
        );

        expect(find.text(''), findsOneWidget);
        await tester.pump(Tempos.letra * 2);
        expect(find.text('Ma'), findsOneWidget);
        expect(concluiu, 0);

        await tester.tap(find.byType(TextoMaquina));
        await tester.pump();
        expect(find.text('Magia!'), findsOneWidget);
        expect(concluiu, 1);
      },
    );

    testWidgets('com disableAnimations exibe texto completo imediatamente', (
      tester,
    ) async {
      var concluiu = 0;

      await tester.pumpWidget(
        _envelopar(
          TextoMaquina('Texto inteiro.', aoConcluir: () => concluiu++),
          disableAnimations: true,
        ),
      );

      expect(find.text('Texto inteiro.'), findsOneWidget);
      expect(concluiu, 1);
    });
  });

  group('Estrelas', () {
    testWidgets(
      'exibe 5 ícones, semântica exata e acende conforme criatividade',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(_envelopar(const Estrelas(criatividade: 4)));
          await tester.pump(Tempos.pop * 4);

          expect(find.byType(Icone), findsNWidgets(5));
          expect(find.byType(ColorFiltered), findsNWidgets(1));
          expect(
            find.bySemanticsLabel('Criatividade: 4 de 5 estrelas'),
            findsOneWidget,
          );
        } finally {
          handle.dispose();
        }
      },
    );
  });

  group('ResultadoFeiticoView e fluxo completo da FolhaFeitico', () {
    testWidgets(
      'exibe interpretação, selos, status, crítico, criatividade e chama onContinuar',
      (tester) async {
        var continuou = 0;
        final resultado = _criarResultado();

        await tester.pumpWidget(
          _envelopar(
            ResultadoFeiticoView(
              resultado: resultado,
              onContinuar: () => continuou++,
            ),
            disableAnimations: true,
          ),
        );

        expect(
          find.byWidgetPredicate(
            (w) =>
                w is TextoContornado &&
                w.texto == 'Piada tão ruim que trava o cérebro',
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((w) => w is Selo && w.texto == 'Atordoar'),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((w) => w is Selo && w.texto == 'Forte'),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is Selo && w.texto == 'Atordoado 2 turnos',
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((w) => w is Selo && w.texto == 'Crítico'),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is Selo && w.texto == '+8 de criatividade',
          ),
          findsOneWidget,
        );
        expect(
          find.text('O goblin congela tentando entender o trocadilho.'),
          findsOneWidget,
        );

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Continuar',
          ),
        );
        await tester.pump();
        expect(continuou, 1);
      },
    );

    testWidgets(
      'exibe narração própria quando fuga é bloqueada contra chefe e omite crítico/ouro quando ausentes',
      (tester) async {
        final bloqueada = _criarResultado(
          efeito: EfeitoFeitico.fugir,
          potencia: Potencia.media,
          valor: 0,
          critico: false,
          criatividade: 2,
          ouroBonus: 0,
          fugaBloqueada: true,
          statusAplicado: null,
        );

        await tester.pumpWidget(
          _envelopar(
            ResultadoFeiticoView(resultado: bloqueada, onContinuar: () {}),
            disableAnimations: true,
          ),
        );

        expect(
          find.byWidgetPredicate(
            (w) => w is Selo && w.texto == 'Fuga bloqueada',
          ),
          findsOneWidget,
        );
        expect(find.text(narracaoFugaBloqueada), findsOneWidget);
        expect(
          find.byWidgetPredicate((w) => w is Selo && w.texto == 'Crítico'),
          findsNothing,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is Selo && w.texto.contains('de criatividade'),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'folha transita de entrada -> DadoD20 -> ResultadoFeiticoView -> fecha devolvendo resultado',
      (tester) async {
        final completer = Completer<ResultadoFeitico?>();
        ResultadoFeitico? retornoFolha;

        await tester.pumpWidget(
          MaterialApp(
            theme: criarTemaMasmorra(),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(400, 800),
                disableAnimations: true,
              ),
              child: Builder(
                builder: (context) {
                  return Scaffold(
                    body: Center(
                      child: Chunk(
                        matiz: Matizes.purple,
                        semantica: 'Abrir folha',
                        onTap: () async {
                          retornoFolha = await mostrarFolhaFeitico(
                            context,
                            feiticoAtual: 1,
                            totalFeiticos: 1,
                            sugestoes: sugestoesPadraoFeitico,
                            onLancar: (_) => completer.future,
                          );
                        },
                        child: const Text('Abrir'),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        await tester.tap(find.text(sugestoesPadraoFeitico.first));
        await tester.pump();
        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Lançar feitiço',
          ),
        );
        await tester.pump();

        expect(find.byType(DadoD20), findsOneWidget);

        final resultadoEsperado = _criarResultado();
        completer.complete(resultadoEsperado);
        await tester.pumpAndSettle();

        expect(find.byType(ResultadoFeiticoView), findsOneWidget);

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is Chunk && w.semantica == 'Continuar',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ResultadoFeiticoView), findsNothing);
        expect(retornoFolha, resultadoEsperado);
      },
    );
  });
}
