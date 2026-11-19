import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';

/// Badge pequeno e arredondado para efeitos, raridades e estados.
///
/// Sempre exibe o texto em [TextoContornado] para que a cor nunca seja a única
/// pista visual.
class Selo extends StatelessWidget {
  /// Cria um selo colorido pelo [matiz] com [icone] opcional à esquerda.
  const Selo(this.texto, {super.key, required this.matiz, this.icone});

  /// Rótulo textual sempre visível no selo.
  final String texto;

  /// Paleta de cores do fundo, borda e contorno do texto.
  final Matiz matiz;

  /// Ícone opcional exibido antes do texto.
  final Widget? icone;

  static const double _tamanhoFonte = 13;
  static const double _tamanhoIcone = 14;

  @override
  Widget build(BuildContext context) {
    final raio = BorderRadius.circular(Raios.pill);
    final rotulo = TextoContornado(
      texto,
      contorno: matiz.edge,
      tamanho: _tamanhoFonte,
      maxLinhas: 1,
      overflow: TextOverflow.ellipsis,
    );

    final conteudo = icone == null
        ? rotulo
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconTheme.merge(
                data: const IconThemeData(
                  color: CoresJogo.branco,
                  size: _tamanhoIcone,
                ),
                child: icone!,
              ),
              const SizedBox(width: Espaco.s1),
              Flexible(child: rotulo),
            ],
          );

    return Container(
      decoration: BoxDecoration(
        borderRadius: raio,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [matiz.top, matiz.base, matiz.bottom],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: raio,
        border: Border.all(color: matiz.edge, width: Contornos.sm),
      ),
      child: ClipRRect(
        borderRadius: raio,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: Espaco.s1 / 2,
              child: ColoredBox(color: CoresJogo.brilhoTopo),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Espaco.s3,
                vertical: Espaco.s1,
              ),
              child: conteudo,
            ),
          ],
        ),
      ),
    );
  }
}
