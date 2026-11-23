import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/modelos/partida.dart';
import 'package:masmorra_viva/game/resumo.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/game/taverna.dart' as taverna;

void main() {
  Partida partidaBase({
    int? salaAtualAndar = 3,
    int ouroGanho = 12,
    List<String> monstrosDerrotados = const ['Goblin', 'Lobo'],
  }) {
    final mapa = gerarMapa(Rng(42));
    return Partida(
      semente: 42,
      mapa: mapa,
      salaAtualAndar: salaAtualAndar,
      salaAtualColuna: salaAtualAndar == null ? null : 0,
      heroi: const Heroi.inicial(),
      ouroGanho: ouroGanho,
      monstrosDerrotados: monstrosDerrotados,
    );
  }

  group('ResumoFim e seleção de feitiço (T5.09)', () {
    test('selecionarMelhorFeitico escolhe maior criatividade e desempata pelo mais recente', () {
      const lista = [
        FeiticoRegistrado(texto: 'Bola de fogo', criatividade: 3),
        FeiticoRegistrado(texto: 'Gato gigante de gelo', criatividade: 5),
        FeiticoRegistrado(texto: 'Sopro fraco', criatividade: 2),
        FeiticoRegistrado(texto: 'Chuva de queijos', criatividade: 5),
      ];

      final melhor = selecionarMelhorFeitico(lista);
      expect(
        melhor,
        const FeiticoRegistrado(texto: 'Chuva de queijos', criatividade: 5),
      );
    });

    test('selecionarMelhorFeitico ignora entradas vazias e retorna null sem feitiços', () {
      expect(selecionarMelhorFeitico(const []), isNull);
      expect(
        selecionarMelhorFeitico(const [
          FeiticoRegistrado(texto: '   ', criatividade: 5),
        ]),
        isNull,
      );
    });

    test(
      'morrer no andar 3 gera "Você caiu no andar 3" e marca novo recorde',
      () {
        final partida = partidaBase(salaAtualAndar: 3, ouroGanho: 14);
        final resumo = montarResumoFim(
          partida: partida,
          vitoria: false,
          metaAnterior: const Meta.inicial(),
          feiticos: const [
            FeiticoRegistrado(texto: 'Raio de pudim', criatividade: 4),
          ],
        );

        expect(resumo.titulo, 'Você caiu no andar 3');
        expect(resumo.vitoria, isFalse);
        expect(resumo.andarAlcancado, 3);
        expect(resumo.monstrosDerrotados, 2);
        expect(resumo.ouroGanho, 14);
        expect(resumo.novoRecorde, isTrue);
        expect(resumo.novoRecordeAndar, isTrue);
        expect(resumo.novoRecordeFeitico, isTrue);
        expect(resumo.maiorAndarRecorde, 3);

        final metaGravada = taverna.registrarFim(
          const Meta.inicial(),
          resumo.paraMeta(),
        );
        expect(metaGravada.recorde.maiorAndar, 3);
        expect(metaGravada.recorde.partidasJogadas, 1);
        expect(metaGravada.recorde.vitorias, 0);
        expect(metaGravada.recorde.melhorFeiticoNome, 'Raio de pudim');
        expect(metaGravada.recorde.melhorFeiticoEstrelas, 4);
      },
    );

    test('vitória no andar 8 gera título dourado e respeita recorde anterior maior', () {
      final partida = partidaBase(salaAtualAndar: 8, ouroGanho: 45);
      const metaAnterior = Meta(
        recorde: RecordeMeta(
          maiorAndar: 8,
          partidasJogadas: 2,
          vitorias: 1,
          melhorFeiticoNome: 'Antigo',
          melhorFeiticoEstrelas: 5,
        ),
      );

      final resumo = montarResumoFim(
        partida: partida,
        vitoria: true,
        metaAnterior: metaAnterior,
        feiticos: const [
          FeiticoRegistrado(texto: 'Chama simples', criatividade: 3),
        ],
      );

      expect(resumo.titulo, 'Você venceu a Masmorra');
      expect(resumo.novoRecorde, isFalse);
      expect(resumo.novoRecordeAndar, isFalse);
      expect(resumo.novoRecordeFeitico, isFalse);
      expect(resumo.maiorAndarRecorde, 8);
    });

    test('usa andarFallback quando salaAtualAndar é nulo e faz round-trip JSON de FeiticoRegistrado', () {
      final partida = partidaBase(salaAtualAndar: null, ouroGanho: 0);
      final resumo = montarResumoFim(
        partida: partida,
        vitoria: false,
        metaAnterior: const Meta.inicial(),
        andarFallback: 5,
      );
      expect(resumo.andarAlcancado, 5);
      expect(resumo.titulo, 'Você caiu no andar 5');

      const original = FeiticoRegistrado(
        texto: 'Martelo de gelatina',
        criatividade: 4,
      );
      expect(FeiticoRegistrado.fromJson(original.toJson()), original);
    });
  });
}
