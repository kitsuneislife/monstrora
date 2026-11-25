import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/ui/jogo/sprites_criaturas.dart';

void main() {
  test('slugCriatura strips accents and joins words with underscores', () {
    expect(slugCriatura('Fantasma do Wi-Fi'), 'fantasma_do_wi_fi');
    expect(slugCriatura('Esqueleto Dançarino'), 'esqueleto_dancarino');
    expect(slugCriatura('Nuvem de Chuva Ácida'), 'nuvem_de_chuva_acida');
  });

  test('every fixed monster, boss and starter has both sprite files', () {
    final dados = jsonDecode(
      File('assets/fallback.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final nomes = [
      for (final m in dados['monstros'] as List) (m as Map)['nome'] as String,
      for (final m in dados['chefes'] as List) (m as Map)['nome'] as String,
      for (final c in criaturasIniciais) c.nome,
    ];
    for (final nome in nomes) {
      for (final costas in [false, true]) {
        final caminho = spriteCriatura(nome, costas: costas);
        expect(caminho, isNotNull, reason: nome);
        expect(File(caminho!).existsSync(), isTrue, reason: caminho);
      }
    }
  });

  test('unknown (AI-generated) monsters have no sprite', () {
    expect(spriteCriatura('Lesma de Teclado'), isNull);
  });
}
