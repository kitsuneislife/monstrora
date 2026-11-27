import 'dart:math' as math;

import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:material_ui/material_ui.dart';

/// Fundo noturno padrão da masmorra: gradiente vertical e uma estampa grande
/// de estrelas e losangos que desliza na diagonal, como nos jogos de hub
/// mobile. Fica parado quando o jogador pede menos movimento.
class FundoMasmorra extends StatefulWidget {
  const FundoMasmorra({super.key, this.child});

  /// Liga o deslize da estampa. Os testes desligam para que
  /// `pumpAndSettle` não espere por uma animação sem fim.
  static bool animado = true;

  final Widget? child;

  @override
  State<FundoMasmorra> createState() => _FundoMasmorraState();
}

class _FundoMasmorraState extends State<FundoMasmorra>
    with SingleTickerProviderStateMixin {
  late final AnimationController _deslize = AnimationController(
    vsync: this,
    duration: Tempos.deslizeFundo,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animar = FundoMasmorra.animado && !reduzirMovimento(context);
    if (animar && !_deslize.isAnimating) {
      _deslize.repeat();
    } else if (!animar && _deslize.isAnimating) {
      _deslize.stop();
    }
  }

  @override
  void dispose() {
    _deslize.dispose();
    super.dispose();
  }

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
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      isComplex: true,
                      painter: _PintorEstampa(_deslize),
                    ),
                  ),
                ),
                ?widget.child,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Estampa em grade alternada: estrela de quatro pontas e losango. Um ciclo
/// da animação desloca a grade um período inteiro na diagonal, então o laço
/// não tem emenda.
class _PintorEstampa extends CustomPainter {
  _PintorEstampa(this.progresso) : super(repaint: progresso);

  final Animation<double> progresso;

  static const double _passo = 72.0;
  static const double _periodo = _passo * 2;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final pincel = Paint()
      ..color = CoresJogo.pontoFundo
      ..style = PaintingStyle.fill;
    final deslize = progresso.value * _periodo;

    var linha = 0;
    for (var y = -_periodo + deslize; y <= size.height + _passo; y += _passo) {
      final deslocLinha = linha.isOdd ? _passo / 2 : 0.0;
      for (
        var x = -_periodo + deslize + deslocLinha;
        x <= size.width + _passo;
        x += _passo
      ) {
        if (linha.isEven) {
          _estrela(canvas, Offset(x, y), 13, pincel);
        } else {
          _losango(canvas, Offset(x, y), 8, pincel);
        }
      }
      linha++;
    }
  }

  void _estrela(Canvas canvas, Offset c, double r, Paint pincel) {
    final miolo = r * 0.32;
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angulo = -math.pi / 2 + i * math.pi / 4;
      final raio = i.isEven ? r : miolo;
      final p = c + Offset(math.cos(angulo) * raio, math.sin(angulo) * raio);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), pincel);
  }

  void _losango(Canvas canvas, Offset c, double r, Paint pincel) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: r * 1.6, height: r * 1.6),
      Radius.circular(r * 0.35),
    );
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(math.pi / 4)
      ..drawRRect(rect, pincel)
      ..restore();
  }

  @override
  bool shouldRepaint(covariant _PintorEstampa oldDelegate) =>
      oldDelegate.progresso != progresso;
}
