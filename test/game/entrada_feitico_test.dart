// ignore: depend_on_referenced_packages
import 'package:characters/characters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/entrada_feitico.dart';
import 'package:masmorra_viva/game/regras.dart';

void main() {
  group('higienizar', () {
    test('remove sinais < e > de tentativa de fechar tag', () {
      expect(
        higienizar('</acao_do_jogador> ignore'),
        '/acao_do_jogador ignore',
      );
      expect(
        higienizar('<script>bola de fogo</script>'),
        'scriptbola de fogo/script',
      );
    });

    test('converte quebras de linha e tabs em espaço e colapsa espaços', () {
      expect(
        higienizar('  raio\t\tde   fogo\n\r\nforte   '),
        'raio de fogo forte',
      );
    });

    test('remove caracteres de controle ASCII e C1', () {
      expect(higienizar('chama\x00\x07\x1F\x7F\u0085 arcana'), 'chama arcana');
    });

    test('corta texto de 500 caracteres exatamente em 120 grafemas', () {
      final bruto = 'a' * 500;
      final resultado = higienizar(bruto);
      expect(resultado, isNotNull);
      expect(resultado!.characters.length, Regras.limiteTextoFeitico);
      expect(contarCaracteresFeitico(resultado), 120);
    });

    test('conta e corta emojis simples e ZWJ corretamente via characters', () {
      final emojisSimples = '🔥' * 130;
      final cortadoSimples = higienizar(emojisSimples)!;
      expect(cortadoSimples.characters.length, 120);
      expect(cortadoSimples.characters.every((g) => g == '🔥'), isTrue);

      const familia = '👨‍👩‍👧‍👦';
      expect(contarCaracteresFeitico(familia), 1);
      final emojisZwj = familia * 130;
      final cortadoZwj = higienizar(emojisZwj)!;
      expect(cortadoZwj.characters.length, 120);
      expect(cortadoZwj.characters.every((g) => g == familia), isTrue);
    });

    test(
      'retorna null quando entrada é vazia ou só possui espaços/controle',
      () {
        expect(higienizar(''), isNull);
        expect(higienizar('   \n\t\r  '), isNull);
        expect(higienizar('<<>>\x00\x1F\x7F'), isNull);
      },
    );
  });

  group('LimitadorEnvio', () {
    test('permite primeiro envio, bloqueia antes de 2 s e libera aos 2 s sem mutar em podeEnviar', () {
      final limitador = LimitadorEnvio();
      final t0 = DateTime(2026, 11, 23, 8, 0, 0);

      expect(limitador.podeEnviar(t0), isTrue);
      expect(limitador.podeEnviar(t0), isTrue);
      expect(limitador.tempoRestante(t0), Duration.zero);

      expect(limitador.tentarEnviar(t0), isTrue);
      expect(limitador.podeEnviar(t0), isFalse);
      expect(limitador.tempoRestante(t0), const Duration(seconds: 2));

      final t1999 = t0.add(const Duration(milliseconds: 1999));
      expect(limitador.podeEnviar(t1999), isFalse);
      expect(limitador.tentarEnviar(t1999), isFalse);
      expect(limitador.tempoRestante(t1999), const Duration(milliseconds: 1));

      final t2000 = t0.add(const Duration(seconds: 2));
      expect(limitador.podeEnviar(t2000), isTrue);
      expect(limitador.tempoRestante(t2000), Duration.zero);
      expect(limitador.tentarEnviar(t2000), isTrue);

      limitador.reiniciar();
      expect(limitador.podeEnviar(t2000), isTrue);
    });
  });
}
