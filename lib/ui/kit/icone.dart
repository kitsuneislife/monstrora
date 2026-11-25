import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Identificadores dos ícones SVG embutidos em `assets/icones/`.
enum NomeIcone {
  atacar('assets/icones/atacar.svg'),
  defender('assets/icones/defender.svg'),
  feitico('assets/icones/feitico.svg'),
  item('assets/icones/item.svg'),
  combate('assets/icones/combate.svg'),
  evento('assets/icones/evento.svg'),
  bau('assets/icones/bau.svg'),
  fogueira('assets/icones/fogueira.svg'),
  chefe('assets/icones/chefe.svg'),
  ouro('assets/icones/ouro.svg'),
  vida('assets/icones/vida.svg'),
  criatividade('assets/icones/criatividade.svg'),
  d20('assets/icones/d20.svg'),
  mochila('assets/icones/mochila.svg'),
  codex('assets/icones/codex.svg'),
  engrenagem('assets/icones/engrenagem.svg'),
  espada('assets/icones/espada.svg'),
  machado('assets/icones/machado.svg'),
  cajado('assets/icones/cajado.svg'),
  adaga('assets/icones/adaga.svg'),
  armadura('assets/icones/armadura.svg'),
  escudo('assets/icones/escudo.svg'),
  capa('assets/icones/capa.svg'),
  anel('assets/icones/anel.svg'),
  colar('assets/icones/colar.svg'),
  amuleto('assets/icones/amuleto.svg'),
  meia('assets/icones/meia.svg'),
  chapeu('assets/icones/chapeu.svg'),
  isca('assets/icones/isca.svg'),
  caneca('assets/icones/caneca.svg'),
  cadeado('assets/icones/cadeado.svg');

  const NomeIcone(this.caminho);

  /// Caminho do asset SVG declarado no pacote.
  final String caminho;
}

/// Exibe um ícone vetorial do kit visual em [tamanho] pontos lógicos.
class Icone extends StatelessWidget {
  /// Cria um widget [Icone] a partir de [nome].
  const Icone(this.nome, {super.key, this.tamanho = 24, this.semantica});

  /// Identificador do ícone exibido.
  final NomeIcone nome;

  /// Largura e altura do ícone em pontos lógicos.
  final double tamanho;

  /// Rótulo de acessibilidade opcional; quando nulo, exclui da semântica.
  final String? semantica;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      nome.caminho,
      width: tamanho,
      height: tamanho,
      semanticsLabel: semantica,
      excludeFromSemantics: semantica == null,
    );
  }
}
