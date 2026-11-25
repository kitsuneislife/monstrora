import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/tema.dart';

/// Direção para onde a [Seta] aponta.
enum DirecaoSeta { esquerda, direita }

/// Chevron branco com contorno escuro, no traço dos ícones do kit.
class Seta extends StatelessWidget {
  /// Cria uma seta apontando para [direcao].
  const Seta(this.direcao, {super.key, this.tamanho = 22});

  /// Para onde a ponta aponta.
  final DirecaoSeta direcao;

  /// Lado do quadrado ocupado pela seta.
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: tamanho,
      child: CustomPaint(painter: _PintorSeta(direcao)),
    );
  }
}

class _PintorSeta extends CustomPainter {
  const _PintorSeta(this.direcao);

  final DirecaoSeta direcao;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final ponta = direcao == DirecaoSeta.esquerda ? w * 0.3 : w * 0.7;
    final base = direcao == DirecaoSeta.esquerda ? w * 0.66 : w * 0.34;
    final caminho = Path()
      ..moveTo(base, h * 0.18)
      ..lineTo(ponta, h * 0.5)
      ..lineTo(base, h * 0.82);
    final traco = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(
        caminho,
        traco
          ..color = CoresJogo.tinta
          ..strokeWidth = w * 0.3,
      )
      ..drawPath(
        caminho,
        traco
          ..color = CoresJogo.branco
          ..strokeWidth = w * 0.16,
      );
  }

  @override
  bool shouldRepaint(_PintorSeta antigo) => antigo.direcao != direcao;
}
