import 'package:masmorra_viva/app/tema.dart';
import 'package:material_ui/material_ui.dart';

/// Fundo noturno padrão da masmorra com gradiente vertical e textura de pontos.
class FundoMasmorra extends StatelessWidget {
  const FundoMasmorra({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          width: constraints.hasBoundedWidth ? constraints.maxWidth : null,
          height: constraints.hasBoundedHeight ? constraints.maxHeight : null,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [CoresJogo.noiteTopo, CoresJogo.noiteBase],
              ),
            ),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      isComplex: true,
                      willChange: false,
                      painter: _PintorPontinhosFundo(),
                    ),
                  ),
                ),
                ?child,
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PintorPontinhosFundo extends CustomPainter {
  const _PintorPontinhosFundo();

  static const double _passo = Espaco.s6;
  static const double _raio = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final Paint pincel = Paint()
      ..color = CoresJogo.pontoFundo
      ..style = PaintingStyle.fill;

    int linha = 0;
    for (double y = _passo / 2; y <= size.height - _raio; y += _passo) {
      final double inicioX = linha.isOdd ? _passo : _passo / 2;
      for (double x = inicioX; x <= size.width - _raio; x += _passo) {
        canvas.drawCircle(Offset(x, y), _raio, pincel);
      }
      linha++;
    }
  }

  @override
  bool shouldRepaint(covariant _PintorPontinhosFundo oldDelegate) => false;
}
