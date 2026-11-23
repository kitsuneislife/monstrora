import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/ia/validador.dart';

void main() {
  late Map<String, dynamic> fallback;
  late List<dynamic> sugestoes;

  setUpAll(() {
    final fallbackCru = File('assets/fallback.json').readAsStringSync();
    fallback = Map<String, dynamic>.from(jsonDecode(fallbackCru) as Map);

    final sugestoesCru = File('assets/sugestoes.json').readAsStringSync();
    sugestoes = List<dynamic>.from(jsonDecode(sugestoesCru) as List);
  });

  group('assets/fallback.json', () {
    test('tem exatamente 20 monstros únicos e válidos sem ajustes', () {
      final monstros = fallback['monstros'] as List<dynamic>;
      expect(monstros, hasLength(20));

      final nomes = <String>{};
      for (var i = 0; i < monstros.length; i++) {
        final mapa = monstros[i] as Map<String, dynamic>;
        final resultado = validarMonstro(jsonEncode(mapa));
        expect(
          resultado.ehValido,
          isTrue,
          reason: 'Monstro $i inválido: ${resultado.motivo}',
        );
        expect(
          resultado.ajustes,
          isEmpty,
          reason:
              'Monstro $i (${mapa['nome']}) teve ajustes: ${resultado.ajustes}',
        );
        final nome = resultado.valorObrigatorio.nome;
        expect(nomes.add(nome), isTrue, reason: 'Nome duplicado: $nome');
      }
    });

    test('tem exatamente 15 eventos únicos e válidos sem ajustes', () {
      final eventos = fallback['eventos'] as List<dynamic>;
      expect(eventos, hasLength(15));

      final titulos = <String>{};
      for (var i = 0; i < eventos.length; i++) {
        final mapa = eventos[i] as Map<String, dynamic>;
        final resultado = validarEvento(jsonEncode(mapa));
        expect(
          resultado.ehValido,
          isTrue,
          reason: 'Evento $i inválido: ${resultado.motivo}',
        );
        expect(
          resultado.ajustes,
          isEmpty,
          reason:
              'Evento $i (${mapa['titulo']}) teve ajustes: ${resultado.ajustes}',
        );
        final titulo = resultado.valorObrigatorio.titulo;
        expect(
          titulos.add(titulo),
          isTrue,
          reason: 'Título duplicado: $titulo',
        );
      }
    });

    test('tem 30 itens únicos (10 por slot) válidos sem ajustes', () {
      final itensPorSlot = fallback['itens'] as Map<String, dynamic>;
      expect(itensPorSlot.keys, containsAll(['arma', 'armadura', 'amuleto']));
      expect(itensPorSlot.keys, hasLength(3));

      final nomes = <String>{};
      var total = 0;
      for (final slot in ['arma', 'armadura', 'amuleto']) {
        final lista = itensPorSlot[slot] as List<dynamic>;
        expect(lista, hasLength(10), reason: 'Slot $slot deve ter 10 itens');

        for (var i = 0; i < lista.length; i++) {
          final jsonItem = jsonEncode(lista[i]);
          final comum = validarItemNome(jsonItem, Raridade.comum);
          final lendario = validarItemNome(jsonItem, Raridade.lendario);

          expect(comum.ehValido, isTrue, reason: 'Item $slot[$i] inválido');
          expect(
            comum.ajustes,
            isEmpty,
            reason: 'Item $slot[$i] (comum) teve ajustes: ${comum.ajustes}',
          );
          expect(lendario.ehValido, isTrue, reason: 'Item $slot[$i] inválido');
          expect(
            lendario.ajustes,
            isEmpty,
            reason:
                'Item $slot[$i] (lendário) teve ajustes: ${lendario.ajustes}',
          );

          final nome = comum.valorObrigatorio.nome;
          expect(nomes.add(nome), isTrue, reason: 'Item duplicado: $nome');
          total++;
        }
      }
      expect(total, 30);
    });

    test('tem 25 narrações únicas por efeito (225 total) válidas sem ajustes', () {
      final narracoes = fallback['narracoes_feitico'] as Map<String, dynamic>;
      expect(
        narracoes.keys,
        unorderedEquals(EfeitoFeitico.values.map((e) => e.name)),
      );

      final todasNarracoes = <String>{};
      var total = 0;
      for (final efeito in EfeitoFeitico.values) {
        final lista = narracoes[efeito.name] as List<dynamic>;
        expect(
          lista,
          hasLength(25),
          reason: 'Efeito ${efeito.name} deve ter 25 narrações',
        );

        for (var i = 0; i < lista.length; i++) {
          final texto = lista[i] as String;
          expect(
            todasNarracoes.add(texto),
            isTrue,
            reason: 'Narração duplicada em ${efeito.name}[$i]: $texto',
          );

          final vereditoJson = jsonEncode({
            'interpretacao': 'Conjuração de teste',
            'efeito': efeito.name,
            'elemento': Elemento.nenhum.name,
            'potencia': Potencia.fraca.name,
            'criatividade': 1,
            'narracao': texto,
          });
          final resultado = validarVeredito(vereditoJson);
          expect(
            resultado.ehValido,
            isTrue,
            reason: 'Veredito inválido em ${efeito.name}[$i]',
          );
          expect(
            resultado.ajustes,
            isEmpty,
            reason:
                'Narração em ${efeito.name}[$i] teve ajustes: ${resultado.ajustes}',
          );
          total++;
        }
      }
      expect(total, 225);
    });

    test('tem exatamente 3 chefes únicos e válidos sem ajustes', () {
      final chefes = fallback['chefes'] as List<dynamic>;
      expect(chefes, hasLength(3));

      final nomes = <String>{};
      for (var i = 0; i < chefes.length; i++) {
        final mapa = chefes[i] as Map<String, dynamic>;
        final resultado = validarChefe(jsonEncode(mapa));
        expect(
          resultado.ehValido,
          isTrue,
          reason: 'Chefe $i inválido: ${resultado.motivo}',
        );
        expect(
          resultado.ajustes,
          isEmpty,
          reason:
              'Chefe $i (${mapa['nome']}) teve ajustes: ${resultado.ajustes}',
        );
        final nome = resultado.valorObrigatorio.nome;
        expect(nomes.add(nome), isTrue, reason: 'Chefe duplicado: $nome');
      }
    });
  });

  group('assets/sugestoes.json', () {
    test('tem 20 sugestões únicas, curtas e sem caracteres proibidos', () {
      expect(sugestoes, hasLength(20));

      final unicas = <String>{};
      final controle = RegExp(r'[\x00-\x1F\x7F]');
      for (var i = 0; i < sugestoes.length; i++) {
        final s = sugestoes[i] as String;
        expect(s.trim(), s, reason: 'Sugestão $i com espaços nas pontas');
        expect(s, isNotEmpty, reason: 'Sugestão $i vazia');
        expect(
          s.length,
          lessThanOrEqualTo(60),
          reason: 'Sugestão $i excede 60 caracteres: $s',
        );
        expect(s.contains('<'), isFalse, reason: 'Sugestão $i contém <');
        expect(s.contains('>'), isFalse, reason: 'Sugestão $i contém >');
        expect(
          controle.hasMatch(s),
          isFalse,
          reason: 'Sugestão $i contém caractere de controle',
        );
        expect(unicas.add(s), isTrue, reason: 'Sugestão duplicada: $s');
      }
    });
  });
}
