import 'package:masmorra_viva/app/tema.dart';
import 'package:material_ui/material_ui.dart';

/// Cartão de papel claro no estilo Stud UI para textos, recompensas e menus.
class Painel extends StatelessWidget {
  const Painel({
    super.key,
    required this.child,
    this.titulo,
    this.matizTitulo,
    this.padding,
  });

  final Widget child;
  final String? titulo;
  final Matiz? matizTitulo;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final String? textoTitulo = titulo;
    final bool temTitulo = textoTitulo != null && textoTitulo.isNotEmpty;

    final Widget conteudo = DefaultTextStyle.merge(
      style: const TextStyle(color: CoresJogo.tinta, fontFamily: Fontes.texto),
      child: child,
    );

    return Container(
      padding: padding ?? const EdgeInsets.all(Espaco.s4),
      decoration: BoxDecoration(
        color: Papel.paper,
        borderRadius: BorderRadius.circular(Raios.lg),
        border: Border.all(color: Matizes.navy.edge, width: Contornos.md),
        boxShadow: const [
          BoxShadow(
            color: CoresJogo.sombraDifusa,
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: !temTitulo
          ? conteudo
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CabecalhoPainel(
                  titulo: textoTitulo,
                  matiz: matizTitulo ?? Matizes.sky,
                ),
                const SizedBox(height: Espaco.s3),
                conteudo,
              ],
            ),
    );
  }
}

class _CabecalhoPainel extends StatelessWidget {
  const _CabecalhoPainel({required this.titulo, required this.matiz});

  final String titulo;
  final Matiz matiz;

  @override
  Widget build(BuildContext context) {
    final TextScaler escala = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: 1.3);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Raios.md),
        boxShadow: [
          BoxShadow(color: matiz.edge, offset: const Offset(0, Lip.sm)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Raios.md),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Raios.md),
            border: Border.all(color: matiz.edge, width: Contornos.md),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [matiz.top, matiz.base, matiz.bottom],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
            child: Stack(
              children: [
                const Positioned(
                  top: Contornos.md,
                  left: 0,
                  right: 0,
                  height: Espaco.s1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: CoresJogo.brilhoTopo),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Espaco.s4,
                    vertical: Espaco.s2,
                  ),
                  child: Semantics(
                    header: true,
                    child: Text(
                      titulo,
                      textScaler: escala,
                      style: TextStyle(
                        fontFamily: Fontes.display,
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: CoresJogo.branco,
                        shadows: [
                          Shadow(color: matiz.edge, offset: const Offset(0, 2)),
                          Shadow(
                            color: matiz.edge,
                            offset: const Offset(1.5, 0),
                          ),
                          Shadow(
                            color: matiz.edge,
                            offset: const Offset(-1.5, 0),
                          ),
                          Shadow(
                            color: matiz.edge,
                            offset: const Offset(0, 1.5),
                          ),
                          Shadow(
                            color: matiz.edge,
                            offset: const Offset(0, -1.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
