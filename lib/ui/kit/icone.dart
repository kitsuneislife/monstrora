import 'package:flutter/widgets.dart';

/// Identificadores dos ícones embutidos em `assets/icones/` (WebP do Gemini,
/// origem em `assets/icones/README.md`).
enum NomeIcone {
  atacar('assets/icones/atacar.webp'),
  defender('assets/icones/defender.webp'),
  feitico('assets/icones/feitico.webp'),
  item('assets/icones/item.webp'),
  combate('assets/icones/combate.webp'),
  evento('assets/icones/evento.webp'),
  bau('assets/icones/bau.webp'),
  fogueira('assets/icones/fogueira.webp'),
  chefe('assets/icones/chefe.webp'),
  ouro('assets/icones/ouro.webp'),
  vida('assets/icones/vida.webp'),
  criatividade('assets/icones/criatividade.webp'),
  d20('assets/icones/d20.webp'),
  mochila('assets/icones/mochila.webp'),
  codex('assets/icones/codex.webp'),
  engrenagem('assets/icones/engrenagem.webp'),
  espada('assets/icones/espada.webp'),
  machado('assets/icones/machado.webp'),
  cajado('assets/icones/cajado.webp'),
  adaga('assets/icones/adaga.webp'),
  armadura('assets/icones/armadura.webp'),
  escudo('assets/icones/escudo.webp'),
  capa('assets/icones/capa.webp'),
  anel('assets/icones/anel.webp'),
  colar('assets/icones/colar.webp'),
  amuleto('assets/icones/amuleto.webp'),
  meia('assets/icones/meia.webp'),
  chapeu('assets/icones/chapeu.webp'),
  isca('assets/icones/isca.webp'),
  caneca('assets/icones/caneca.webp'),
  cadeado('assets/icones/cadeado.webp');

  const NomeIcone(this.caminho);

  /// Caminho do asset WebP declarado no pacote.
  final String caminho;
}

/// Exibe um ícone do kit visual em [tamanho] pontos lógicos.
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
    return Image.asset(
      nome.caminho,
      width: tamanho,
      height: tamanho,
      filterQuality: FilterQuality.medium,
      semanticLabel: semantica,
      excludeFromSemantics: semantica == null,
    );
  }
}
