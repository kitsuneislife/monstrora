import 'package:masmorra_viva/game/modelos/monstro.dart';

/// Nome curto de exibição para um [Traco] de monstro.
String nomeTraco(Traco traco) {
  return switch (traco) {
    Traco.blindado => 'Blindado',
    Traco.espinhoso => 'Espinhoso',
    Traco.regenera => 'Regenera',
    Traco.furioso => 'Furioso',
    Traco.oportunista => 'Oportunista',
  };
}

/// Descrição curta de UI explicando o efeito do [traco].
String descricaoTraco(Traco traco) {
  return switch (traco) {
    Traco.blindado => 'Casca grossa: golpes neutros fazem metade do dano.',
    Traco.espinhoso => 'Bateu, levou: devolve parte do dano recebido.',
    Traco.regenera => 'Remendo infinito: recupera um pouco de PV todo turno.',
    Traco.furioso =>
      'Fica bravo apanhando: bate mais forte abaixo de metade do PV.',
    Traco.oportunista =>
      'Olho vivo: castiga com dano extra quem entra numa troca.',
  };
}
