import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/tempos.dart';

/// Raios de luz rotativos desenhados com [CustomPainter] em [RepaintBoundary].
class Raios extends StatefulWidget {
  /// Cria um halo de [quantidade] raios na cor [cor].
  const Raios({
    super.key,
    required this.cor,
    this.tamanho = 260,
    this.quantidade = 12,
    this.girar = true,
  });

  /// Cor base dos raios com transparência suave nas pontas.
  final Color cor;

  /// Largura e altura da área quadrada dos raios em pontos lógicos.
  final double tamanho;

  /// Quantidade de feixes distribuídos em 360 graus.
  final int quantidade;

  /// Define se os raios giram continuamente (respeita reduzir movimento).
  final bool girar;

  @override
  State<Raios> createState() => _RaiosState();
}

class _RaiosState extends State<Raios> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: Tempos.raiosGiro);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sincronizarAnimacao();
  }

  @override
  void didUpdateWidget(covariant Raios oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.girar != widget.girar) {
      _sincronizarAnimacao();
    }
  }

  void _sincronizarAnimacao() {
    final desabilitado = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final deveGirar = widget.girar && !desabilitado;
    if (deveGirar) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: SizedBox.square(
            dimension: widget.tamanho,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Transform.rotate(
                  angle: _controller.value * math.pi * 2,
                  child: child,
                );
              },
              child: CustomPaint(
                painter: _PintorRaios(
                  cor: widget.cor,
                  quantidade: math.max(1, widget.quantidade),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PintorRaios extends CustomPainter {
  const _PintorRaios({required this.cor, required this.quantidade});

  final Color cor;
  final int quantidade;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final centro = Offset(size.width / 2, size.height / 2);
    final raio = math.min(size.width, size.height) / 2;
    final passo = (math.pi * 2) / quantidade;
    final meiaLargura = passo * 0.24;

    final shader = RadialGradient(
      colors: [cor.withValues(alpha: 0.45), cor.withValues(alpha: 0.0)],
    ).createShader(Rect.fromCircle(center: centro, radius: raio));

    final tinta = Paint()
      ..style = PaintingStyle.fill
      ..shader = shader;

    for (var i = 0; i < quantidade; i++) {
      final angulo = i * passo;
      final a1 = angulo - meiaLargura;
      final a2 = angulo + meiaLargura;
      final feixe = Path()
        ..moveTo(centro.dx, centro.dy)
        ..lineTo(
          centro.dx + math.cos(a1) * raio,
          centro.dy + math.sin(a1) * raio,
        )
        ..lineTo(
          centro.dx + math.cos(a2) * raio,
          centro.dy + math.sin(a2) * raio,
        )
        ..close();
      canvas.drawPath(feixe, tinta);
    }
  }

  @override
  bool shouldRepaint(covariant _PintorRaios oldDelegate) {
    return oldDelegate.cor != cor || oldDelegate.quantidade != quantidade;
  }
}

/// Partículas de brilho cintilantes desenhadas com [CustomPainter] em [RepaintBoundary].
class BrilhosRevelacao extends StatefulWidget {
  /// Cria brilhos em quatro pontas ao redor da área central.
  const BrilhosRevelacao({
    super.key,
    required this.cor,
    this.tamanho = 260,
    this.animar = true,
  });

  /// Cor das estrelas de brilho.
  final Color cor;

  /// Largura e altura da área quadrada dos brilhos em pontos lógicos.
  final double tamanho;

  /// Define se os brilhos pulsam continuamente (respeita reduzir movimento).
  final bool animar;

  @override
  State<BrilhosRevelacao> createState() => _BrilhosRevelacaoState();
}

class _BrilhosRevelacaoState extends State<BrilhosRevelacao>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: Tempos.brilho);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sincronizarAnimacao();
  }

  @override
  void didUpdateWidget(covariant BrilhosRevelacao oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animar != widget.animar) {
      _sincronizarAnimacao();
    }
  }

  void _sincronizarAnimacao() {
    final desabilitado = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final deveAnimar = widget.animar && !desabilitado;
    if (deveAnimar) {
      if (!_controller.isAnimating) {
        _controller.repeat(reverse: true);
      }
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: SizedBox.square(
            dimension: widget.tamanho,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _PintorBrilhos(
                    cor: widget.cor,
                    progresso: _controller.value,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PintorBrilhos extends CustomPainter {
  const _PintorBrilhos({required this.cor, required this.progresso});

  final Color cor;
  final double progresso;

  static const List<({double dx, double dy, double raio, double fase})>
  _pontos = [
    (dx: -0.78, dy: -0.58, raio: 10, fase: 0.00),
    (dx: 0.76, dy: -0.62, raio: 12, fase: 0.18),
    (dx: -0.84, dy: 0.14, raio: 8, fase: 0.36),
    (dx: 0.86, dy: 0.10, raio: 9, fase: 0.54),
    (dx: -0.58, dy: 0.74, raio: 11, fase: 0.72),
    (dx: 0.62, dy: 0.72, raio: 10, fase: 0.86),
    (dx: 0.00, dy: -0.88, raio: 9, fase: 0.42),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final centro = Offset(size.width / 2, size.height / 2);
    final alcance = math.min(size.width, size.height) / 2;

    for (final ponto in _pontos) {
      final onda = 0.5 + 0.5 * math.sin((progresso + ponto.fase) * math.pi * 2);
      final escala = 0.45 + 0.55 * onda;
      final opacidade = 0.35 + 0.65 * onda;
      final pos = Offset(
        centro.dx + ponto.dx * alcance,
        centro.dy + ponto.dy * alcance,
      );
      _desenharEstrela(
        canvas,
        pos,
        ponto.raio * escala,
        Paint()..color = cor.withValues(alpha: opacidade),
      );
    }
  }

  void _desenharEstrela(
    Canvas canvas,
    Offset centro,
    double raio,
    Paint tinta,
  ) {
    final interno = raio * 0.28;
    final caminho = Path()
      ..moveTo(centro.dx, centro.dy - raio)
      ..lineTo(centro.dx + interno, centro.dy - interno)
      ..lineTo(centro.dx + raio, centro.dy)
      ..lineTo(centro.dx + interno, centro.dy + interno)
      ..lineTo(centro.dx, centro.dy + raio)
      ..lineTo(centro.dx - interno, centro.dy + interno)
      ..lineTo(centro.dx - raio, centro.dy)
      ..lineTo(centro.dx - interno, centro.dy - interno)
      ..close();
    canvas.drawPath(caminho, tinta);
  }

  @override
  bool shouldRepaint(covariant _PintorBrilhos oldDelegate) {
    return oldDelegate.cor != cor || oldDelegate.progresso != progresso;
  }
}
