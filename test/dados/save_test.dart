import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/dados/save.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/modelos/partida.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/resumo.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/inicio/tela_inicio.dart';
import 'package:masmorra_viva/ui/telas/mapa/tela_mapa.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ia/fonte_falsa.dart';

void main() {
  late String fallbackJson;

  setUpAll(() {
    fallbackJson = File('assets/fallback.json').readAsStringSync();
  });

  group('Save (T5.11)', () {
    test(
      'faz ida e volta de JSON de Meta e Partida com campos completos',
      () async {
        SharedPreferences.setMockInitialValues({});
        final save = await Save.abrir();

        const itemLendario = Item(
          id: 'lamina-aurora',
          slot: Slot.arma,
          raridade: Raridade.lendario,
          bonus: 9,
          efeitoEspecial: EfeitoItem.queimar,
          nome: 'Lâmina da Aurora',
          descricao: 'Espada solar que ilumina corredores escuros.',
          icone: 'espada',
        );
        const metaEsperada = Meta(
          ouro: 135,
          niveisMelhorias: {Melhoria.coracaoDePedra: 2, Melhoria.bracoForte: 1},
          codex: [
            EntradaCodex(
              id: 'lamina-aurora',
              nome: 'Lâmina da Aurora',
              descricao: 'Espada solar que ilumina corredores escuros.',
              efeito: EfeitoItem.queimar,
              icone: 'espada',
              dataIso: '2026-11-23',
            ),
          ],
          recorde: RecordeMeta(
            maiorAndar: 6,
            partidasJogadas: 4,
            vitorias: 1,
            melhorFeiticoNome: 'Furacão de queijo',
            melhorFeiticoEstrelas: 5,
          ),
          config: ConfigJogo(
            reduzirMovimento: true,
            som: false,
            vibracao: true,
            voz: false,
          ),
        );

        await save.salvarMeta(metaEsperada);
        expect(save.carregarMeta(), metaEsperada);

        final mapa = gerarMapa(Rng(77));
        final sala1 = salasAlcancaveis(mapa, null).first;
        final mapaComSala = mapa.copyWith(
          salas: [
            for (final s in mapa.salas)
              if (s.andar == sala1.andar && s.coluna == sala1.coluna)
                s.copyWith(resolvida: true)
              else
                s,
          ],
        );
        final partidaEsperada = await () async {
          final fonte = FonteFalsa();
          final chefe = await fonte.gerarChefe(const ResumoPartida());
          return Partida(
            semente: 77,
            contadorRng: 18,
            mapa: mapaComSala,
            salaAtualAndar: sala1.andar,
            salaAtualColuna: sala1.coluna,
            heroi: const Heroi(
              bonusPv: 10,
              bonusAtq: 1,
              bonusDef: 1,
              pocoes: 2,
              equipamento: Equipamento(arma: itemLendario),
              mochila: [itemLendario],
            ).copyWith(pv: 33),
            ouroGanho: 22,
            feiticosMarcantes: const ['Explosão de pudim'],
            monstrosDerrotados: const ['Goblin 1-0'],
            feiticosRestantes: 1,
            chefe: chefe,
          );
        }();
        const feiticos = [
          FeiticoRegistrado(texto: 'Explosão de pudim', criatividade: 4),
        ];

        await save.salvarPartida(partidaEsperada, feiticos: feiticos);
        final salva = await save.carregarPartidaComFeiticos();
        expect(salva, isNotNull);
        expect(salva!.partida, partidaEsperada);
        expect(salva.feiticos, feiticos);
        expect(await save.carregarPartida(), partidaEsperada);

        final prefs = await SharedPreferences.getInstance();
        final rawMeta = jsonDecode(
          prefs.getString(Save.chaveMeta)!,
        ) as Map<String, dynamic>;
        final rawPartida = jsonDecode(
          prefs.getString(Save.chavePartida)!,
        ) as Map<String, dynamic>;
        expect(rawMeta['versao'], Save.versaoAtual);
        expect(rawPartida['versao'], Save.versaoAtual);
      },
    );

    test(
      'versão desconhecida descarta a partida mas mantém a meta intacta',
      () async {
        final mapa = gerarMapa(Rng(9));
        final jsonMetaFuturo = {
          'versao': 99,
          'ouro': 210,
          'niveisMelhorias': {
            'coracaoDePedra': 2,
            'melhoriaFuturaInexistente': 4,
          },
          'codex': [
            {
              'id': 'item-1',
              'nome': 'Amuleto Solar',
              'descricao': 'Brilha sem parar.',
              'efeito': 'sorte',
              'icone': 'amuleto',
              'dataIso': '2026-11-23',
            },
            {
              'id': 'item-futuro',
              'nome': 'Item Desconhecido',
              'descricao': 'Efeito novo.',
              'efeito': 'efeito_futuro',
              'icone': 'espada',
              'dataIso': '2027-01-01',
            },
          ],
          'recorde': {
            'maiorAndar': 7,
            'partidasJogadas': 5,
            'vitorias': 1,
            'melhorFeiticoNome': 'Raio doce',
            'melhorFeiticoEstrelas': 4,
          },
          'config': {'reduzirMovimento': true},
        };
        final jsonPartidaFuturo = {
          'versao': 99,
          'semente': 9,
          'contadorRng': 0,
          'mapa': mapa.toJson(),
          'heroi': const Heroi.inicial().toJson(),
        };

        SharedPreferences.setMockInitialValues({
          Save.chaveMeta: jsonEncode(jsonMetaFuturo),
          Save.chavePartida: jsonEncode(jsonPartidaFuturo),
        });
        final save = await Save.abrir();

        expect(save.lerPartidaSalva(), isNull);
        expect(await save.carregarPartida(), isNull);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.containsKey(Save.chavePartida), isFalse);
        expect(prefs.containsKey(Save.chaveMeta), isTrue);

        final metaCarregada = save.carregarMeta();
        expect(metaCarregada.ouro, 210);
        expect(metaCarregada.nivelDe(Melhoria.coracaoDePedra), 2);
        expect(metaCarregada.codex, hasLength(1));
        expect(metaCarregada.codex.first.id, 'item-1');
        expect(metaCarregada.recorde.maiorAndar, 7);
        expect(metaCarregada.config.reduzirMovimento, isTrue);
      },
    );

    test('save antigo de Partida sem equipe falha de forma controlada e devolve null preservando Meta', () async {
      final mapa = gerarMapa(Rng(3));
      final jsonPartidaAntigo = {
        'versao': Save.versaoAtual,
        'semente': 3,
        'contadorRng': 0,
        'mapa': mapa.toJson(),
        'heroi': {
          'pvBase': 30,
          'atqBase': 5,
          'defBase': 1,
          'pv': 30,
          'equipamento': {'arma': null, 'armadura': null, 'amuleto': null},
          'pocoes': 0,
          'mochila': const <Object>[],
          'status': const <Object>[],
        },
      };
      const meta = Meta(ouro: 90);
      SharedPreferences.setMockInitialValues({
        Save.chaveMeta: jsonEncode({
          'versao': Save.versaoAtual,
          ...meta.toJson(),
        }),
        Save.chavePartida: jsonEncode(jsonPartidaAntigo),
      });
      final save = await Save.abrir();

      expect(() => Partida.fromJson(jsonPartidaAntigo), throwsFormatException);
      expect(save.lerPartidaSalva(), isNull);
      expect(await save.carregarPartida(), isNull);
      expect(save.carregarMeta().ouro, 90);
    });

    test('partida salva ao sair de cada sala até o andar 5 restaura igual, re-gera andar 6 ao continuar e apaga no Fim', () async {
      SharedPreferences.setMockInitialValues({});
      final save1 = await Save.abrir();
      final fonte1 = FonteFalsa();

      final container1 = ProviderContainer(
        overrides: [
          fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
          saveProvider.overrideWithValue(save1),
          metaInicialProvider.overrideWithValue(save1.carregarMeta()),
          partidaSalvaInicialProvider.overrideWithValue(
            await save1.carregarPartidaComFeiticos(),
          ),
          fonteLocalProvider.overrideWithValue(
            FonteLocal(fallbackJson, Rng(42)),
          ),
          fonteConteudoProvider.overrideWithValue(fonte1),
        ],
      );

      container1
          .read(metaProvider.notifier)
          .definirMeta(
            const Meta(
              niveisMelhorias: {
                Melhoria.coracaoDePedra: 6,
                Melhoria.bracoForte: 5,
                Melhoria.peleGrossa: 4,
              },
            ),
          );

      final ctrl1 = container1.read(partidaProvider.notifier);
      ctrl1.novaPartida(42);
      await Future<void>.delayed(Duration.zero);

      for (var andar = 1; andar <= 5; andar++) {
        final atual = container1.read(partidaProvider)!;
        final proxima = salasAlcancaveis(atual.mapa, atual.salaAtual).first;
        await ctrl1.entrarSalaComConteudo(proxima);

        if (proxima.tipo == TipoSala.combate) {
          while (ctrl1.combateAtual!.resultado ==
              ResultadoCombate.emAndamento) {
            ctrl1.atacar();
          }
        } else if (proxima.tipo == TipoSala.evento) {
          ctrl1.escolherOpcao(0);
        } else if (proxima.tipo == TipoSala.fogueira) {
          ctrl1.descansar();
        }
        ctrl1.resolverSala();
      }

      final partidaNoAndar5 = container1.read(partidaProvider)!;
      final metaAntesReiniciar = container1.read(metaProvider);
      expect(partidaNoAndar5.salaAtualAndar, 5);
      expect(partidaNoAndar5.salaAtual!.resolvida, isTrue);
      await Future<void>.delayed(Duration.zero);
      container1.dispose();

      // Simula reabrir o app com nova instância de Save sobre as mesmas prefs.
      final save2 = await Save.abrir();
      final fonte2 = FonteFalsa();
      final container2 = ProviderContainer(
        overrides: [
          fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
          saveProvider.overrideWithValue(save2),
          metaInicialProvider.overrideWithValue(save2.carregarMeta()),
          partidaSalvaInicialProvider.overrideWithValue(
            await save2.carregarPartidaComFeiticos(),
          ),
          fonteLocalProvider.overrideWithValue(
            FonteLocal(fallbackJson, Rng(42)),
          ),
          fonteConteudoProvider.overrideWithValue(fonte2),
        ],
      );
      addTearDown(container2.dispose);

      expect(container2.read(temPartidaSalvaProvider), isTrue);
      expect(container2.read(metaProvider), metaAntesReiniciar);

      final ctrl2 = container2.read(partidaProvider.notifier);
      expect(ctrl2.continuarPartidaSalva(), isTrue);

      final restaurada = container2.read(partidaProvider)!;
      expect(restaurada, partidaNoAndar5);
      expect(restaurada.salaAtualAndar, 5);

      await Future<void>.delayed(Duration.zero);
      expect(fonte2.chamadasParaAndar(6), 1);

      final salaAndar6 = salasAlcancaveis(
        restaurada.mapa,
        restaurada.salaAtual,
      ).first;
      expect(salaAndar6.andar, 6);
      await ctrl2.entrarSalaComConteudo(salaAndar6);
      expect(container2.read(partidaProvider)!.salaAtualAndar, 6);

      // Encerrar partida apaga partida_v1 mas preserva ouro e recorde da meta.
      ctrl2.terminar(vitoria: false);
      await Future<void>.delayed(Duration.zero);

      expect(container2.read(temPartidaSalvaProvider), isFalse);
      expect(await save2.carregarPartida(), isNull);
      final metaPosFim = save2.carregarMeta();
      expect(metaPosFim.ouro, metaAntesReiniciar.ouro);
      expect(metaPosFim.recorde.maiorAndar, 6);
      expect(metaPosFim.recorde.partidasJogadas, 1);
    });

    testWidgets(
      'TelaInicio exibe Continuar quando há partida salva no andar 5 e abre TelaMapa restaurada',
      (tester) async {
        tester.view.physicalSize = const Size(450, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        SharedPreferences.setMockInitialValues({});
        final save = await Save.abrir();

        final mapa = gerarMapa(Rng(42));
        final sala5 = mapa.salasDoAndar(5).first;
        final mapaComAndar5 = mapa.copyWith(
          salas: [
            for (final s in mapa.salas)
              if (s.andar == sala5.andar && s.coluna == sala5.coluna)
                s.copyWith(resolvida: true)
              else
                s,
          ],
        );
        final partidaSalva = Partida(
          semente: 42,
          contadorRng: 10,
          mapa: mapaComAndar5,
          salaAtualAndar: sala5.andar,
          salaAtualColuna: sala5.coluna,
          heroi: const Heroi.inicial().copyWith(pv: 24),
          ouroGanho: 18,
        );
        await save.salvarPartida(partidaSalva);

        final fonte = FonteFalsa();
        final container = ProviderContainer(
          overrides: [
            fallbackJsonInicialProvider.overrideWithValue(fallbackJson),
            saveProvider.overrideWithValue(save),
            metaInicialProvider.overrideWithValue(save.carregarMeta()),
            partidaSalvaInicialProvider.overrideWithValue(
              await save.carregarPartidaComFeiticos(),
            ),
            fonteLocalProvider.overrideWithValue(
              FonteLocal(fallbackJson, Rng(42)),
            ),
            fonteConteudoProvider.overrideWithValue(fonte),
          ],
        );
        addTearDown(container.dispose);
        container.read(configProvider.notifier).definirReduzirMovimento(true);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: criarTemaMasmorra(),
              initialRoute: Rotas.inicio,
              onGenerateRoute: gerarRota,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: child!,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TelaInicio), findsOneWidget);
        final botaoContinuar = find.byWidgetPredicate(
          (w) => w is Chunk && w.semantica == 'Continuar',
        );
        expect(botaoContinuar, findsOneWidget);

        await tester.tap(botaoContinuar);
        await tester.pumpAndSettle();

        expect(find.byType(TelaMapa), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is TextoContornado && w.texto == 'Andar 6 de 8',
          ),
          findsOneWidget,
        );
        expect(container.read(partidaProvider), partidaSalva);
        expect(fonte.chamadasParaAndar(6), 1);

        // Encerrar a partida limpa o save e oculta Continuar ao voltar ao Início.
        container.read(partidaProvider.notifier).terminar(vitoria: false);
        await tester.pump(Tempos.toque);
        expect(container.read(temPartidaSalvaProvider), isFalse);
      },
    );
  });
}
