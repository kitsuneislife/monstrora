import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';

void main() {
  test('enums de partes tem a contagem esperada', () {
    expect(CorMonstro.values, hasLength(6));
    expect(CorpoMonstro.values, hasLength(6));
    expect(OlhosMonstro.values, hasLength(17));
    expect(BocaMonstro.values, hasLength(14));
    expect(BracosMonstro.values, hasLength(5));
    expect(PernasMonstro.values, hasLength(5));
    expect(ChifresMonstro.values, hasLength(7));
  });

  test('ChifresMonstro.nenhum nao possui caminho para nenhuma cor', () {
    expect(ChifresMonstro.nenhum.caminhos, isEmpty);
    for (final cor in CorMonstro.values) {
      expect(ChifresMonstro.nenhum.caminho(cor), isNull);
    }
  });

  test('CorMonstro.roxo aponta para os arquivos dark do pacote Kenney', () {
    expect(CorMonstro.roxo.codigoArquivo, 'dark');
    expect(
      CorpoMonstro.a.caminho(CorMonstro.roxo),
      'assets/monstros/body_darkA.png',
    );
  });

  test('todos os caminhos emitidos existem em disco e cobrem os PNGs', () {
    final caminhos = <String>[
      for (final corpo in CorpoMonstro.values)
        for (final cor in CorMonstro.values) corpo.caminho(cor),
      for (final bracos in BracosMonstro.values)
        for (final cor in CorMonstro.values) bracos.caminho(cor),
      for (final pernas in PernasMonstro.values)
        for (final cor in CorMonstro.values) pernas.caminho(cor),
      for (final chifre in ChifresMonstro.values)
        if (chifre != ChifresMonstro.nenhum)
          for (final cor in CorMonstro.values) chifre.caminho(cor)!,
      for (final olhos in OlhosMonstro.values) olhos.caminho,
      for (final boca in BocaMonstro.values) boca.caminho,
    ];

    expect(caminhos, hasLength(163));
    expect(caminhos.toSet(), hasLength(163));

    for (final caminho in caminhos) {
      expect(caminho, startsWith('assets/monstros/'));
      expect(
        File(caminho).existsSync(),
        isTrue,
        reason: 'Asset ausente em disco: $caminho',
      );
    }
  });
}
