import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';

/// Dado d20 roxo giratório com brilhos enquanto a IA julga o feitiço livre.
class DadoD20 extends StatefulWidget {
  /// Cria o indicador de espera com [tamanho] em pontos lógicos para o dado.
  const DadoD20({super.key, this.tamanho = 72, this.reduzirMovimento});

  /// Diâmetro do ícone d20 central.
  final double tamanho;

  /// Sobrescreve a preferência global de reduzir movimento quando informado.
  final bool? reduzirMovimento;

  @override
  State<DadoD20> createState() => _DadoD20State();
}

class _DadoD20State extends State<DadoD20> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduzirMovimento = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: Tempos.dadoMinimo);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sincronizarMovimento();
  }

  @override
  void didUpdateWidget(covariant DadoD20 oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reduzirMovimento != widget.reduzirMovimento) {
      _sincronizarMovimento();
    }
  }

  void _sincronizarMovimento() {
    _reduzirMovimento = reduzirMovimento(
      context,
      preferencia: widget.reduzirMovimento,
    );
    if (_reduzirMovimento) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final area = widget.tamanho * 1.75;
    final iconeDado = Icone(NomeIcone.d20, tamanho: widget.tamanho);

    return Semantics(
      container: true,
      excludeSemantics: true,
      liveRegion: true,
      label: 'O destino decide',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Espaco.s4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RepaintBoundary(
              child: SizedBox.square(
                dimension: area,
                child: _reduzirMovimento
                    ? Center(child: iconeDado)
                    : AnimatedBuilder(
                        animation: _controller,
                        builder: (context, icone) {
                          final progresso = _controller.value;
                          final angulo = progresso * math.pi * 2;
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _BrilhosDadoPainter(
                                    progresso: progresso,
                                  ),
                                ),
                              ),
                              Transform.rotate(angle: angulo, child: icone),
                            ],
                          );
                        },
                        child: iconeDado,
                      ),
              ),
            ),
            const SizedBox(height: Espaco.s3),
            TextoContornado(
              'O destino decide…',
              contorno: Matizes.purple.edge,
              tamanho: 18,
              alinhamento: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _BrilhosDadoPainter extends CustomPainter {
  const _BrilhosDadoPainter({required this.progresso});

  final double progresso;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final raio = size.shortestSide * 0.41;
    const pontos = 6;

    for (var i = 0; i < pontos; i++) {
      final fase = (progresso + i / pontos) % 1.0;
      final angulo = (i / pontos) * math.pi * 2 + progresso * math.pi * 2;
      final pulso = 0.45 + 0.55 * math.sin(fase * math.pi * 2).abs();
      final pos = Offset(
        centro.dx + math.cos(angulo) * raio,
        centro.dy + math.sin(angulo) * raio,
      );
      final tamanhoEstrela = (4.0 + (i.isEven ? 3.0 : 1.5)) * pulso;
      final cor = i % 3 == 0
          ? CoresJogo.branco
          : (i.isEven ? Matizes.purple.top : Matizes.purple.base);

      final paint = Paint()
        ..color = cor.withValues(alpha: 0.45 + 0.55 * pulso)
        ..style = PaintingStyle.fill;

      _desenharEstrelaQuatroPontas(canvas, pos, tamanhoEstrela, paint);
    }
  }

  void _desenharEstrelaQuatroPontas(
    Canvas canvas,
    Offset centro,
    double raioExterno,
    Paint paint,
  ) {
    final raioInterno = raioExterno * 0.34;
    final caminho = Path()
      ..moveTo(centro.dx, centro.dy - raioExterno)
      ..lineTo(centro.dx + raioInterno, centro.dy - raioInterno)
      ..lineTo(centro.dx + raioExterno, centro.dy)
      ..lineTo(centro.dx + raioInterno, centro.dy + raioInterno)
      ..lineTo(centro.dx, centro.dy + raioExterno)
      ..lineTo(centro.dx - raioInterno, centro.dy + raioInterno)
      ..lineTo(centro.dx - raioExterno, centro.dy)
      ..lineTo(centro.dx - raioInterno, centro.dy - raioInterno)
      ..close();
    canvas.drawPath(caminho, paint);
  }

  @override
  bool shouldRepaint(covariant _BrilhosDadoPainter oldDelegate) =>
      oldDelegate.progresso != progresso;
}
