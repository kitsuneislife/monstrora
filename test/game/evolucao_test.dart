import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/evolucao.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/regras.dart';

void main() {
  group('evolução no nível 4 (T8.09)', () {
    test(
      'ganharXp evolui exatamente ao atingir o nível 4 de forma determinística',
      () {
        final base = Criatura.inicial(
          const ConteudoMonstro(
            nome: 'Brasinha',
            descricao: 'Faísca inquieta.',
            personalidade: 'Valente',
            aparencia: AparenciaMonstro(
              corpo: CorpoMonstro.a,
              cor: CorMonstro.vermelho,
              olhos: OlhosMonstro.angryRed,
              boca: BocaMonstro.a,
              bracos: BracosMonstro.a,
              pernas: PernasMonstro.a,
              chifres: ChifresMonstro.nenhum,
            ),
            elemento: Elemento.fogo,
            fraqueza: Elemento.gelo,
            falaEntrada: 'Quente!',
            falaDerrota: 'Apagou.',
          ),
        );

        final nivel3 = base.ganharXp(
          Regras.xpParaNivel(1) + Regras.xpParaNivel(2),
        );
        expect(nivel3.nivel, 3);
        expect(nivel3.evoluida, isFalse);
        expect(nivel3.conteudo.nome, 'Brasinha');

        final nivel4A = nivel3.ganharXp(Regras.xpParaNivel(3));
        final nivel4B = nivel3.ganharXp(Regras.xpParaNivel(3));

        expect(nivel4A.nivel, 4);
        expect(nivel4A.evoluida, isTrue);
        expect(nivel4A, nivel4B);

        expect(
          nivel4A.conteudo.aparencia.chifres,
          isNot(ChifresMonstro.nenhum),
        );
        expect(nivel4A.conteudo.aparencia.bracos, isNot(BracosMonstro.a));
        expect(nivel4A.conteudo.aparencia.pernas, isNot(PernasMonstro.a));

        final sufixosFogo = sufixosEvolucao[Elemento.fogo]!;
        expect(
          sufixosFogo.any((s) => nivel4A.conteudo.nome == 'Brasinha $s'),
          isTrue,
        );

        // Subir ao nível 5 não aplica segundo sufixo.
        final nivel5 = nivel4A.ganharXp(Regras.xpParaNivel(4));
        expect(nivel5.nivel, 5);
        expect(nivel5.conteudo.nome, nivel4A.conteudo.nome);
      },
    );

    test(
      'JSON de Criatura faz ida e volta e aceita save antigo sem evoluida',
      () {
        final evoluida = criaturaInicialFogo.ganharXp(
          Regras.xpParaNivel(1) + Regras.xpParaNivel(2) + Regras.xpParaNivel(3),
        );
        expect(evoluida.evoluida, isTrue);

        final json = evoluida.toJson();
        expect(json['evoluida'], isTrue);
        expect(Criatura.fromJson(json), evoluida);

        final jsonAntigo = Map<String, dynamic>.from(json)..remove('evoluida');
        final restauradaAntiga = Criatura.fromJson(jsonAntigo);
        expect(restauradaAntiga.evoluida, isFalse);
      },
    );
  });
}
