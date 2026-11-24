import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';

/// Retorna o rótulo em PT-BR (sentence case) correspondente a [elemento].
String rotuloElemento(Elemento elemento) {
  return switch (elemento) {
    Elemento.fogo => 'Fogo',
    Elemento.gelo => 'Gelo',
    Elemento.terra => 'Terra',
    Elemento.raio => 'Raio',
    Elemento.luz => 'Luz',
    Elemento.sombra => 'Sombra',
    Elemento.nenhum => 'Neutro',
  };
}

/// Retorna o [Matiz] do kit visual associado a [elemento].
Matiz matizElemento(Elemento elemento) {
  return switch (elemento) {
    Elemento.fogo => Matizes.orange,
    Elemento.gelo => Matizes.sky,
    Elemento.terra => Matizes.green,
    Elemento.raio => Matizes.gold,
    Elemento.luz => Matizes.gold,
    Elemento.sombra => Matizes.purple,
    Elemento.nenhum => Matizes.cloud,
  };
}

/// Selo colorido que exibe o nome do [elemento] com o matiz correspondente.
class SeloElemento extends StatelessWidget {
  /// Cria um selo para [elemento].
  const SeloElemento(this.elemento, {super.key});

  /// Elemento exibido no selo.
  final Elemento elemento;

  @override
  Widget build(BuildContext context) {
    return Selo(rotuloElemento(elemento), matiz: matizElemento(elemento));
  }
}
