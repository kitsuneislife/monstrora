import 'dart:math';

import 'package:masmorra_viva/game/loot.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/partida.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';

/// Resultado mecânico da escolha de uma opção em um evento narrativo.
class ResultadoEvento {
  /// Cria um resultado com o novo estado da [partida] e os deltas aplicados.
  const ResultadoEvento({
    required this.partida,
    this.deltaOuro = 0,
    this.deltaPv = 0,
    this.itemSorteado,
    this.deltaAtq = 0,
    this.deltaDef = 0,
  });

  /// Estado atualizado da partida após aplicar a opção do evento.
  final Partida partida;

  /// Variação aplicada ao ouro acumulado na partida.
  final int deltaOuro;

  /// Variação efetiva aplicada aos pontos de vida atuais do herói.
  final int deltaPv;

  /// Item sorteado quando o efeito for [EfeitoEvento.ganhaItem], ou `null`.
  final ItemSorteado? itemSorteado;

  /// Variação efetiva no ataque efetivo do herói (negativa em maldições).
  final int deltaAtq;

  /// Variação efetiva na defesa efetiva do herói (negativa em maldições).
  final int deltaDef;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResultadoEvento &&
          runtimeType == other.runtimeType &&
          partida == other.partida &&
          deltaOuro == other.deltaOuro &&
          deltaPv == other.deltaPv &&
          itemSorteado == other.itemSorteado &&
          deltaAtq == other.deltaAtq &&
          deltaDef == other.deltaDef;

  @override
  int get hashCode => Object.hash(
    partida,
    deltaOuro,
    deltaPv,
    itemSorteado,
    deltaAtq,
    deltaDef,
  );
}

/// Aplica o efeito e a intensidade de [opcao] sobre [partida] usando [rng].
ResultadoEvento aplicarOpcao(Partida partida, OpcaoEvento opcao, Rng rng) {
  final heroi = partida.heroi;

  switch (opcao.efeito) {
    case EfeitoEvento.ganhaOuro:
      final ganho = _ouroPorIntensidade(opcao.intensidade);
      return ResultadoEvento(
        partida: partida.copyWith(ouroGanho: partida.ouroGanho + ganho),
        deltaOuro: ganho,
      );

    case EfeitoEvento.perdeVida:
      final dano = _danoPorIntensidade(opcao.intensidade);
      final novoPv = heroi.pv <= Regras.pvMinimoPerdeVida
          ? heroi.pv
          : max(Regras.pvMinimoPerdeVida, heroi.pv - dano);
      final novoHeroi = heroi.copyWith(pv: novoPv);
      return ResultadoEvento(
        partida: partida.copyWith(heroi: novoHeroi),
        deltaPv: novoPv - heroi.pv,
      );

    case EfeitoEvento.cura:
      final cura = _curaPorIntensidade(opcao.intensidade);
      final pvMaximo = heroi.pvMax;
      final novoPv = heroi.pv >= pvMaximo
          ? heroi.pv
          : min(pvMaximo, heroi.pv + cura);
      final novoHeroi = heroi.copyWith(pv: novoPv);
      return ResultadoEvento(
        partida: partida.copyWith(heroi: novoHeroi),
        deltaPv: novoPv - heroi.pv,
      );

    case EfeitoEvento.ganhaItem:
      final avancosAntes = rng.avancos;
      final item = sortearItem(
        rng,
        minima: _raridadeMinimaPorIntensidade(opcao.intensidade),
        sorte: heroi.temEfeito(EfeitoItem.sorte),
      );
      final avancosConsumidos = rng.avancos - avancosAntes;
      return ResultadoEvento(
        partida: partida.copyWith(
          contadorRng: partida.contadorRng + avancosConsumidos,
        ),
        itemSorteado: item,
      );

    case EfeitoEvento.maldicao:
      final (penalidadeAtq, penalidadeDef) = _maldicaoPorIntensidade(
        opcao.intensidade,
      );
      final novoHeroi = heroi.copyWith(
        maldicaoAtq: heroi.maldicaoAtq + penalidadeAtq,
        maldicaoDef: heroi.maldicaoDef + penalidadeDef,
      );
      return ResultadoEvento(
        partida: partida.copyWith(heroi: novoHeroi),
        deltaAtq: novoHeroi.atqEfetivo - heroi.atqEfetivo,
        deltaDef: novoHeroi.defEfetiva - heroi.defEfetiva,
      );

    case EfeitoEvento.nada:
      return ResultadoEvento(partida: partida);
  }
}

int _ouroPorIntensidade(Intensidade intensidade) => switch (intensidade) {
  Intensidade.leve => Regras.ouroEventoLeve,
  Intensidade.media => Regras.ouroEventoMedia,
  Intensidade.forte => Regras.ouroEventoForte,
};

int _danoPorIntensidade(Intensidade intensidade) => switch (intensidade) {
  Intensidade.leve => Regras.danoEventoLeve,
  Intensidade.media => Regras.danoEventoMedia,
  Intensidade.forte => Regras.danoEventoForte,
};

int _curaPorIntensidade(Intensidade intensidade) => switch (intensidade) {
  Intensidade.leve => Regras.curaEventoLeve,
  Intensidade.media => Regras.curaEventoMedia,
  Intensidade.forte => Regras.curaEventoForte,
};

Raridade _raridadeMinimaPorIntensidade(Intensidade intensidade) =>
    switch (intensidade) {
      Intensidade.leve => Raridade.comum,
      Intensidade.media => Raridade.raro,
      Intensidade.forte => Raridade.epico,
    };

(int, int) _maldicaoPorIntensidade(Intensidade intensidade) =>
    switch (intensidade) {
      Intensidade.leve => (Regras.maldicaoLeveAtq, 0),
      Intensidade.media => (Regras.maldicaoMediaAtq, Regras.maldicaoMediaDef),
      Intensidade.forte => (Regras.maldicaoForteAtq, 0),
    };
