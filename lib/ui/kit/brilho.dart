import 'package:masmorra_viva/app/tema.dart';
import 'package:material_ui/material_ui.dart';

/// Brilho do estilo Stud UI: luz branca no topo que some em gradiente,
/// em vez de uma faixa chapada. Vai dentro de um `Stack` já recortado.
class BrilhoTopo extends StatelessWidget {
  /// Cria o brilho cobrindo [fracao] da altura, a partir do topo.
  const BrilhoTopo({super.key, this.fracao = 0.5, this.raio = 0});

  /// Parte da altura do pai coberta pelo brilho.
  final double fracao;

  /// Raio dos cantos de cima, igual ao do recorte do pai.
  final double raio;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Align(
          alignment: Alignment.topCenter,
          child: FractionallySizedBox(
            heightFactor: fracao,
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(raio)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    CoresJogo.brilhoTopo,
                    CoresJogo.brilhoTopo.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sombra suave na base, par do [BrilhoTopo]. Vai dentro de um `Stack`.
class SombraBase extends StatelessWidget {
  /// Cria a sombra com [altura] em pixels.
  const SombraBase({super.key, this.altura = Espaco.s2});

  /// Altura da sombra.
  final double altura;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      height: altura,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                CoresJogo.sombraBase.withValues(alpha: 0),
                CoresJogo.sombraBase,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
