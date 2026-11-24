import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/regras.dart';

/// Criatura inicial de fogo: ágil e quente, forte contra gelo.
const ConteudoMonstro inicialFogo = ConteudoMonstro(
  nome: 'Brasinha',
  descricao: 'Pequena criatura de brasas vivas que estala ao correr.',
  personalidade: 'Impulsiva e corajosa',
  aparencia: AparenciaMonstro(
    corpo: CorpoMonstro.a,
    cor: CorMonstro.vermelho,
    olhos: OlhosMonstro.angryRed,
    boca: BocaMonstro.closedFangs,
    bracos: BracosMonstro.b,
    pernas: PernasMonstro.a,
    chifres: ChifresMonstro.hornSmall,
  ),
  elemento: Elemento.fogo,
  fraqueza: Elemento.raio,
  falaEntrada: 'Brasinha faísca pronta para o ataque!',
  falaDerrota: 'As fagulhas de Brasinha se apagam devagar.',
);

/// Criatura inicial de gelo: firme e calma, forte contra terra.
const ConteudoMonstro inicialGelo = ConteudoMonstro(
  nome: 'Geada',
  descricao: 'Criatura cristalina cercada por uma névoa fria.',
  personalidade: 'Calma e atenta',
  aparencia: AparenciaMonstro(
    corpo: CorpoMonstro.c,
    cor: CorMonstro.azul,
    olhos: OlhosMonstro.blue,
    boca: BocaMonstro.closedHappy,
    bracos: BracosMonstro.a,
    pernas: PernasMonstro.c,
    chifres: ChifresMonstro.earRound,
  ),
  elemento: Elemento.gelo,
  fraqueza: Elemento.fogo,
  falaEntrada: 'Geada sopra um vento gelado na sala!',
  falaDerrota: 'O gelo de Geada trinca e ela recua.',
);

/// Criatura inicial de terra: robusta e constante, forte contra raio.
const ConteudoMonstro inicialTerra = ConteudoMonstro(
  nome: 'Pedregulho',
  descricao: 'Criatura compacta de pedra e musgo com passos pesados.',
  personalidade: 'Teimosa e leal',
  aparencia: AparenciaMonstro(
    corpo: CorpoMonstro.e,
    cor: CorMonstro.verde,
    olhos: OlhosMonstro.cuteDark,
    boca: BocaMonstro.closedTeeth,
    bracos: BracosMonstro.d,
    pernas: PernasMonstro.b,
    chifres: ChifresMonstro.hornLarge,
  ),
  elemento: Elemento.terra,
  fraqueza: Elemento.gelo,
  falaEntrada: 'Pedregulho bate os punhos no chão!',
  falaDerrota: 'Pedregulho cai com um baque surdo.',
);

/// Lista fixa das 3 criaturas iniciais selecionáveis no início da partida.
const List<ConteudoMonstro> criaturasIniciais = [
  inicialFogo,
  inicialGelo,
  inicialTerra,
];

/// Instância padrão de nível 1 usada como fallback em `Heroi.inicial()`.
const Criatura criaturaInicialFogo = Criatura(
  conteudo: inicialFogo,
  pv: Regras.pvInicial,
);

/// Devolve o conteúdo da criatura inicial correspondente a [elemento].
ConteudoMonstro inicialDe(Elemento elemento) {
  return switch (elemento) {
    Elemento.gelo => inicialGelo,
    Elemento.terra => inicialTerra,
    _ => inicialFogo,
  };
}
