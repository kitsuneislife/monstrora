import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';

void main() {
  group('PartidaController', () {
    test('joga combate com semente fixa só com atacar até vitória, credita ouro na hora e resolve sala', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      var notificacoes = 0;
      container.listen(partidaProvider, (anterior, proximo) {
        notificacoes++;
      });

      final controller = container.read(partidaProvider.notifier);
      final partidaInicial = controller.novaPartida(42);
      expect(partidaInicial.semente, 42);
      expect(partidaInicial.heroi.pv, Regras.pvInicial);
      expect(controller.combateAtual, isNull);

      final salaAndar1 = salasAlcancaveis(partidaInicial.mapa, null).first;
      expect(salaAndar1.andar, 1);
      expect(salaAndar1.tipo, TipoSala.combate);

      controller.entrarSala(salaAndar1);
      expect(controller.combateAtual, isNotNull);
      expect(controller.combateAtual!.resultado, ResultadoCombate.emAndamento);

      var turnos = 0;
      while (controller.combateAtual!.resultado ==
              ResultadoCombate.emAndamento &&
          turnos < 30) {
        final eventos = controller.atacar();
        expect(eventos, isNotEmpty);
        expect(controller.ultimosEventos, eventos);
        turnos++;
      }

      expect(controller.combateAtual!.resultado, ResultadoCombate.vitoria);
      expect(controller.ultimosEventos, isNotEmpty);
      expect(notificacoes, greaterThanOrEqualTo(3));

      final ouroEsperado = Regras.ouroMonstro(salaAndar1.andar);
      final partidaPosCombate = container.read(partidaProvider)!;
      final meta = container.read(metaProvider);
      expect(partidaPosCombate.ouroGanho, ouroEsperado);
      expect(meta.ouro, ouroEsperado);
      expect(
        partidaPosCombate.monstrosDerrotados,
        contains(monstroFixoConteudo.nome),
      );

      controller.resolverSala();
      final partidaResolvida = container.read(partidaProvider)!;
      expect(partidaResolvida.salaAtual!.resolvida, isTrue);
      expect(controller.combateAtual, isNull);
    });

    test('combate perdido encerra partida automaticamente e registra derrota na meta', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(partidaProvider.notifier);
      controller.iniciarCombateFixo(semente: 42, andar: 12, pocoes: 0);

      var turnos = 0;
      while (controller.combateAtual!.resultado ==
              ResultadoCombate.emAndamento &&
          turnos < 40) {
        controller.atacar();
        turnos++;
      }

      expect(controller.combateAtual!.resultado, ResultadoCombate.derrota);
      expect(container.read(partidaProvider)!.terminada, isTrue);

      final meta = container.read(metaProvider);
      expect(meta.recorde.partidasJogadas, 1);
      expect(meta.recorde.vitorias, 0);
      expect(meta.recorde.maiorAndar, 12);

      // Chamar terminar novamente não duplica o registro na meta.
      controller.terminar(vitoria: false);
      expect(container.read(metaProvider).recorde.partidasJogadas, 1);
    });

    test(
      'executa defender e usarPocao após comprar Mochila Velha na Taverna',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final metaController = container.read(metaProvider.notifier);
        metaController.adicionarOuro(Regras.custosMochilaVelha.first);
        metaController.comprarMelhoria(Melhoria.mochilaVelha);

        final controller = container.read(partidaProvider.notifier);
        final partida = controller.novaPartida(7);
        expect(partida.heroi.pocoes, 1);

        final salaAndar1 = salasAlcancaveis(partida.mapa, null).first;
        controller.entrarSala(salaAndar1);

        final eventosDefesa = controller.defender();
        expect(
          eventosDefesa.any((e) => e.tipo == TipoEventoCombate.defesa),
          isTrue,
        );
        expect(controller.ultimosEventos, eventosDefesa);

        final eventosPocao = controller.usarPocao();
        expect(
          eventosPocao.any((e) => e.tipo == TipoEventoCombate.cura),
          isTrue,
        );
        expect(container.read(partidaProvider)!.heroi.pocoes, 0);
      },
    );

    test('entrarSala valida partida ativa e alcançabilidade', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(partidaProvider.notifier);
      const salaAvulsa = Sala(andar: 1, coluna: 0, tipo: TipoSala.combate);
      expect(() => controller.entrarSala(salaAvulsa), throwsStateError);

      final partida = controller.novaPartida(99);
      final salaAndar2 = partida.mapa.salasDoAndar(2).first;
      expect(() => controller.entrarSala(salaAndar2), throwsStateError);
    });
  });

  group('ConfigController', () {
    test('alterna preferências de acessibilidade e substitui configuração', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(configProvider.notifier);
      expect(container.read(configProvider), const ConfigJogo());

      controller.definirReduzirMovimento(true);
      controller.definirSom(false);
      controller.definirVibracao(false);
      controller.definirVoz(false);

      expect(
        container.read(configProvider),
        const ConfigJogo(
          reduzirMovimento: true,
          som: false,
          vibracao: false,
          voz: false,
        ),
      );

      controller.definirConfig(const ConfigJogo());
      expect(container.read(configProvider), const ConfigJogo());
    });
  });

  group('MetaController', () {
    test('compra melhorias, valida ouro insuficiente e cataloga lendário', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(metaProvider.notifier);
      expect(
        () => controller.comprarMelhoria(Melhoria.coracaoDePedra),
        throwsStateError,
      );

      controller.adicionarOuro(100);
      controller.comprarMelhoria(Melhoria.coracaoDePedra);
      controller.comprarMelhoria(Melhoria.bracoForte);

      final meta = container.read(metaProvider);
      expect(meta.nivelDe(Melhoria.coracaoDePedra), 1);
      expect(meta.nivelDe(Melhoria.bracoForte), 1);
      expect(
        meta.ouro,
        100 - Regras.custosCoracaoDePedra.first - Regras.custosBracoForte.first,
      );

      const lendario = Item(
        id: 'espada-solar',
        slot: Slot.arma,
        raridade: Raridade.lendario,
        bonus: 8,
        efeitoEspecial: EfeitoItem.queimar,
        nome: 'Espada solar',
        descricao: 'Lâmina incandescente forjada no coração da masmorra.',
        icone: 'espada',
      );
      controller.registrarItemLendario(lendario, dataIso: '2026-11-19');
      expect(container.read(metaProvider).codex, hasLength(1));
      expect(container.read(metaProvider).codex.first.id, 'espada-solar');

      controller.definirMeta(const Meta.inicial());
      expect(container.read(metaProvider), const Meta.inicial());

      controller.adicionarOuro(500);
      expect(
        () => controller.comprarMelhoria(Melhoria.brasaAcolhedora),
        throwsStateError,
      );
    });

    test('descansar na fogueira aplica bonusCuraFogueira e respeita pvMax', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container
          .read(metaProvider.notifier)
          .definirMeta(
            const Meta(
              niveisMelhorias: {
                Melhoria.coracaoDePedra: 3,
                Melhoria.brasaAcolhedora: 2,
              },
            ),
          );

      final ctl = container.read(partidaProvider.notifier);
      ctl.iniciarCombateFixo(semente: 42, andar: 7, pocoes: 0);
      final inicial = container.read(partidaProvider)!;
      final pvMax = inicial.heroi.pvMax;
      expect(inicial.heroi.bonusCuraFogueira, closeTo(0.30, 1e-9));
      final esperado = (pvMax * (Regras.curaFogueiraFracao + 0.30)).round();

      // Recebe dano até faltar mais que a cura total para validar o valor exato.
      while (container.read(partidaProvider)!.heroi.pv > pvMax - esperado &&
          !container.read(partidaProvider)!.terminada) {
        ctl.atacar();
      }
      final pvAntes = container.read(partidaProvider)!.heroi.pv;
      expect(pvAntes, greaterThan(0));
      expect(pvAntes, lessThanOrEqualTo(pvMax - esperado));

      final curado = ctl.descansar();
      expect(curado, esperado);
      expect(container.read(partidaProvider)!.heroi.pv, pvAntes + esperado);

      // Novo descanso próximo ao máximo respeita o teto pvMax.
      final faltavaParaMax = pvMax - container.read(partidaProvider)!.heroi.pv;
      final curadoTeto = ctl.descansar();
      expect(curadoTeto, faltavaParaMax);
      expect(container.read(partidaProvider)!.heroi.pv, pvMax);
    });

    test('chanceDomarAtual soma bonusDomar do herói', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container
          .read(metaProvider.notifier)
          .definirMeta(
            const Meta(
              niveisMelhorias: {
                Melhoria.bolsaDeIscas: 2,
                Melhoria.mochilaVelha: 1,
                Melhoria.lacoFirme: 2,
              },
            ),
          );

      final ctl = container.read(partidaProvider.notifier);
      final partida = ctl.novaPartida(42);
      final salaCombate = salasAlcancaveis(
        partida.mapa,
        null,
      ).firstWhere((s) => s.tipo == TipoSala.combate);
      ctl.entrarSala(salaCombate);

      expect(
        ctl.chanceDomarAtual,
        closeTo(Regras.chanceDomarBase + 0.10, 0.0001),
      );
    });

    test('PartidaController expõe chanceDomarAtual, domar sem loot e abrirBau com isca', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctl = container.read(partidaProvider.notifier);
      ctl.novaPartida(42);
      expect(ctl.chanceDomarAtual, isNull);

      final salaCombate = salasAlcancaveis(
        container.read(partidaProvider)!.mapa,
        null,
      ).firstWhere((s) => s.tipo == TipoSala.combate);
      ctl.entrarSala(salaCombate);

      expect(ctl.chanceDomarAtual, closeTo(Regras.chanceDomarBase, 0.0001));

      // Golpeia até poder domar ou vencer; garante que domar vitória não dá loot.
      for (var i = 0; i < 20; i++) {
        final combate = ctl.combateAtual;
        if (combate == null ||
            combate.resultado != ResultadoCombate.emAndamento) {
          break;
        }
        final eventos = ctl.domar();
        if (eventos.any((e) => e.tipo == TipoEventoCombate.domado)) {
          expect(ctl.ultimoLootCombate, isNull);
          expect(ctl.chanceDomarAtual, isNull);
          break;
        }
      }

      // Testa queda de isca em baús ao longo de várias sementes.
      var ganhouIscaEmAlgumBau = false;
      for (var semente = 1; semente <= 30; semente++) {
        ctl.novaPartida(semente);
        final antes = container.read(partidaProvider)!.heroi.iscas;
        await ctl.abrirBau();
        final depois = container.read(partidaProvider)!.heroi.iscas;
        if (depois == antes + 1) {
          ganhouIscaEmAlgumBau = true;
          break;
        }
      }
      expect(ganhouIscaEmAlgumBau, isTrue);
    });
  });
}
