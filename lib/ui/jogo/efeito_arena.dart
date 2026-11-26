import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/status.dart';

/// Kinds of one-shot effects painted over the combat arena.
enum TipoEfeitoArena {
  fogo,
  gelo,
  raio,
  terra,
  sombra,
  luz,
  neutro,
  escudo,
  cura,
  poeira,
  domar,
  fumaca,
}

/// Impact effect for a hit of [elemento].
TipoEfeitoArena efeitoDoElemento(Elemento elemento) => switch (elemento) {
  Elemento.fogo => TipoEfeitoArena.fogo,
  Elemento.gelo => TipoEfeitoArena.gelo,
  Elemento.raio => TipoEfeitoArena.raio,
  Elemento.terra => TipoEfeitoArena.terra,
  Elemento.sombra => TipoEfeitoArena.sombra,
  Elemento.luz => TipoEfeitoArena.luz,
  Elemento.nenhum => TipoEfeitoArena.neutro,
};

/// Impact effect for a damage tick of [status].
TipoEfeitoArena efeitoDoStatus(TipoStatus? status) =>
    status == TipoStatus.queimando
    ? TipoEfeitoArena.fogo
    : TipoEfeitoArena.neutro;

/// A short painted burst (particles, shield, sparkles) that plays once and
/// calls [aoConcluir]. Everything is drawn with a [CustomPainter]; no assets.
class EfeitoArena extends StatefulWidget {
  /// Creates a burst of [tipo]. [semente] varies the particle layout and
  /// [forte] makes it bigger (critical hits).
  const EfeitoArena({
    super.key,
    required this.tipo,
    this.semente = 0,
    this.forte = false,
    this.aoConcluir,
  });

  /// Side of the square the effect is painted in.
  static const double lado = 200;

  /// How long each kind of effect plays.
  static Duration duracaoDe(TipoEfeitoArena tipo) => switch (tipo) {
    TipoEfeitoArena.neutro => const Duration(milliseconds: 380),
    TipoEfeitoArena.raio => const Duration(milliseconds: 420),
    TipoEfeitoArena.fogo ||
    TipoEfeitoArena.luz => const Duration(milliseconds: 520),
    TipoEfeitoArena.gelo ||
    TipoEfeitoArena.fumaca ||
    TipoEfeitoArena.poeira => const Duration(milliseconds: 560),
    TipoEfeitoArena.sombra ||
    TipoEfeitoArena.escudo => const Duration(milliseconds: 620),
    TipoEfeitoArena.terra => const Duration(milliseconds: 640),
    TipoEfeitoArena.cura => const Duration(milliseconds: 760),
    TipoEfeitoArena.domar => const Duration(milliseconds: 900),
  };

  /// Effect to paint.
  final TipoEfeitoArena tipo;

  /// Seed for the particle layout, so two bursts never look identical.
  final int semente;

  /// Paints a larger burst.
  final bool forte;

  /// Called once the effect finishes.
  final VoidCallback? aoConcluir;

  @override
  State<EfeitoArena> createState() => _EfeitoArenaState();
}

class _EfeitoArenaState extends State<EfeitoArena>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(
            vsync: this,
            duration: EfeitoArena.duracaoDe(widget.tipo),
          )
          ..addStatusListener(_aoMudarStatus)
          ..forward();
  }

  @override
  void dispose() {
    _controller
      ..removeStatusListener(_aoMudarStatus)
      ..dispose();
    super.dispose();
  }

  void _aoMudarStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      widget.aoConcluir?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(
        child: SizedBox.square(
          dimension: EfeitoArena.lado,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              painter: PintorEfeitoArena(
                tipo: widget.tipo,
                progresso: _controller.value,
                semente: widget.semente,
                forte: widget.forte,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints one frame of a [TipoEfeitoArena] at [progresso] in `[0, 1]`.
class PintorEfeitoArena extends CustomPainter {
  /// Creates the painter for [tipo] at [progresso].
  const PintorEfeitoArena({
    required this.tipo,
    required this.progresso,
    this.semente = 0,
    this.forte = false,
  });

  /// Effect being painted.
  final TipoEfeitoArena tipo;

  /// Animation progress in `[0, 1]`.
  final double progresso;

  /// Particle layout seed.
  final int semente;

  /// Larger burst for critical hits.
  final bool forte;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progresso.clamp(0.0, 1.0);
    if (t >= 1.0) {
      return;
    }
    final c = size.center(Offset.zero);
    final s = size.shortestSide * (forte ? 1.0 : 0.82);
    final rnd = math.Random(semente * 7919 + tipo.index);
    switch (tipo) {
      case TipoEfeitoArena.fogo:
        _fogo(canvas, c, s, t, rnd);
      case TipoEfeitoArena.gelo:
        _gelo(canvas, c, s, t, rnd);
      case TipoEfeitoArena.raio:
        _raio(canvas, c, s, t);
      case TipoEfeitoArena.terra:
        _terra(canvas, c, s, t, rnd);
      case TipoEfeitoArena.sombra:
        _sombra(canvas, c, s, t, rnd);
      case TipoEfeitoArena.luz:
        _luz(canvas, c, s, t, rnd);
      case TipoEfeitoArena.neutro:
        _neutro(canvas, c, s, t, rnd);
      case TipoEfeitoArena.escudo:
        _escudo(canvas, c, s, t);
      case TipoEfeitoArena.cura:
        _cura(canvas, c, s, t, rnd);
      case TipoEfeitoArena.poeira:
        _poeiraChao(canvas, c, s, t, rnd);
      case TipoEfeitoArena.domar:
        _domar(canvas, c, s, t, rnd);
      case TipoEfeitoArena.fumaca:
        _fumaca(canvas, c, s, t, rnd);
    }
  }

  // Fades in over the first [entrada] and out over the last [saida].
  static double _envelope(
    double t, {
    double entrada = 0.0,
    double saida = 0.4,
  }) {
    final a = entrada <= 0 ? 1.0 : (t / entrada).clamp(0.0, 1.0);
    final b = ((1.0 - t) / saida).clamp(0.0, 1.0);
    return math.min(a, b);
  }

  static Offset _dir(double angulo) =>
      Offset(math.cos(angulo), math.sin(angulo));

  static Paint _preenchimento(Color cor, double alpha) => Paint()
    ..style = PaintingStyle.fill
    ..color = cor.withValues(alpha: alpha.clamp(0.0, 1.0));

  static Paint _traco(Color cor, double alpha, double largura) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = largura
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = cor.withValues(alpha: alpha.clamp(0.0, 1.0));

  static Paint _brilho(Color cor, double alpha, double raioBlur) =>
      _preenchimento(cor, alpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, raioBlur);

  static Path _faisca(Offset c, double r) {
    final f = r * 0.28;
    return Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + f, c.dy - f, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + f, c.dy + f, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - f, c.dy + f, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - f, c.dy - f, c.dx, c.dy - r)
      ..close();
  }

  static void _desenharFaisca(
    Canvas canvas,
    Offset c,
    double r,
    Color cor,
    Color borda,
    double alpha,
  ) {
    if (r <= 0.5 || alpha <= 0) {
      return;
    }
    final path = _faisca(c, r);
    canvas
      ..drawPath(path, _traco(borda, alpha, 2.2))
      ..drawPath(path, _preenchimento(cor, alpha));
  }

  void _fogo(Canvas canvas, Offset c, double s, double t, math.Random rnd) {
    final eo = Curves.easeOutCubic.transform(t);
    final flash = (1.0 - t / 0.45).clamp(0.0, 1.0);
    if (flash > 0) {
      canvas
        ..drawCircle(
          c,
          s * (0.12 + 0.12 * eo),
          _brilho(Matizes.orange.base, 0.75 * flash, 10),
        )
        ..drawCircle(
          c,
          s * 0.08 * (1 + eo),
          _brilho(Matizes.gold.top, flash, 6),
        );
    }
    const brasas = 16;
    for (var i = 0; i < brasas; i++) {
      final angulo = (i / brasas) * math.pi * 2 + rnd.nextDouble() * 0.5;
      final alcance = s * (0.2 + rnd.nextDouble() * 0.24);
      final tamanho = s * (0.022 + rnd.nextDouble() * 0.026);
      final atraso = rnd.nextDouble() * 0.15;
      final lt = ((t - atraso) / (1 - atraso)).clamp(0.0, 1.0);
      if (lt <= 0) {
        continue;
      }
      final p =
          c +
          _dir(angulo) * alcance * Curves.easeOutCubic.transform(lt) +
          Offset(0, -s * 0.16 * lt * lt);
      final r = tamanho * (1.0 - lt * 0.85);
      final cor = Color.lerp(
        Matizes.gold.top,
        lt < 0.5 ? Matizes.orange.base : Matizes.red.base,
        (lt * 1.6).clamp(0.0, 1.0),
      )!;
      final alpha = _envelope(lt, saida: 0.35);
      canvas
        ..drawCircle(p, r + 1.6, _preenchimento(Matizes.red.edge, alpha * 0.8))
        ..drawCircle(p, r, _preenchimento(cor, alpha));
    }
  }

  void _gelo(Canvas canvas, Offset c, double s, double t, math.Random rnd) {
    final eo = Curves.easeOutCubic.transform(t);
    final alphaAnel = (1.0 - t).clamp(0.0, 1.0);
    canvas.drawCircle(
      c,
      s * (0.08 + 0.3 * eo),
      _traco(Matizes.sky.top, alphaAnel * 0.9, 5 * (1 - t) + 1),
    );
    const cacos = 9;
    for (var i = 0; i < cacos; i++) {
      final angulo = (i / cacos) * math.pi * 2 + rnd.nextDouble() * 0.4;
      final distancia = s * (0.06 + (0.26 + rnd.nextDouble() * 0.1) * eo);
      final comprimento =
          s * (0.075 + rnd.nextDouble() * 0.05) * (1 - t * 0.35);
      final largura = comprimento * 0.34;
      final d = _dir(angulo);
      final n = Offset(-d.dy, d.dx);
      final base = c + d * distancia;
      final ponta = base + d * comprimento;
      final cauda = base - d * comprimento * 0.35;
      final path = Path()
        ..moveTo(ponta.dx, ponta.dy)
        ..lineTo(base.dx + n.dx * largura, base.dy + n.dy * largura)
        ..lineTo(cauda.dx, cauda.dy)
        ..lineTo(base.dx - n.dx * largura, base.dy - n.dy * largura)
        ..close();
      final alpha = _envelope(t, saida: 0.4);
      canvas
        ..drawPath(path, _traco(Matizes.sky.edge, alpha, 3))
        ..drawPath(path, _preenchimento(Matizes.sky.top, alpha))
        ..drawLine(base, ponta, _traco(CoresJogo.branco, alpha * 0.85, 1.4));
    }
    for (var i = 0; i < 6; i++) {
      final p =
          c +
          Offset(
            (rnd.nextDouble() - 0.5) * s * 0.7,
            (rnd.nextDouble() - 0.5) * s * 0.6,
          );
      final atraso = rnd.nextDouble() * 0.4;
      final lt = ((t - atraso) / 0.5).clamp(0.0, 1.0);
      final r = s * 0.05 * math.sin(math.pi * lt);
      _desenharFaisca(canvas, p, r, CoresJogo.branco, Matizes.sky.edge, 1);
    }
  }

  void _raio(Canvas canvas, Offset c, double s, double t) {
    final flash = (1.0 - t / 0.3).clamp(0.0, 1.0);
    if (flash > 0) {
      canvas.drawCircle(
        c,
        s * 0.22,
        _brilho(Matizes.gold.top, 0.8 * flash, 14),
      );
    }
    // Re-roll the zigzags a few times so the bolts flicker.
    final quadro = (t * 7).floor();
    final rnd = math.Random(semente * 31 + quadro);
    final crescimento = Curves.easeOut.transform((t * 2.6).clamp(0.0, 1.0));
    final alpha = t < 0.7
        ? (quadro.isEven ? 1.0 : 0.75)
        : ((1 - t) / 0.3).clamp(0.0, 1.0);
    const raios = 5;
    for (var i = 0; i < raios; i++) {
      final angulo =
          (i / raios) * math.pi * 2 +
          (semente % 7) * 0.3 +
          rnd.nextDouble() * 0.2;
      final d = _dir(angulo);
      final n = Offset(-d.dy, d.dx);
      final comprimento = s * (0.36 + rnd.nextDouble() * 0.1) * crescimento;
      final path = Path()
        ..moveTo(c.dx + d.dx * s * 0.05, c.dy + d.dy * s * 0.05);
      const segmentos = 4;
      for (var k = 1; k <= segmentos; k++) {
        final ao = s * 0.05 + comprimento * k / segmentos;
        final desvio = k == segmentos
            ? 0.0
            : (rnd.nextDouble() - 0.5) * s * 0.11;
        final p = c + d * ao + n * desvio;
        path.lineTo(p.dx, p.dy);
      }
      canvas
        ..drawPath(path, _traco(Matizes.gold.edge, alpha, 7))
        ..drawPath(path, _traco(Matizes.gold.base, alpha, 4.5))
        ..drawPath(path, _traco(CoresJogo.branco, alpha, 1.8));
    }
  }

  void _terra(Canvas canvas, Offset c, double s, double t, math.Random rnd) {
    final eo = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < 5; i++) {
      final angulo = math.pi * (0.1 + 0.8 * i / 4);
      final p = c + Offset(math.cos(angulo) * s * 0.2 * eo, s * 0.08);
      canvas.drawCircle(
        p,
        s * (0.05 + 0.05 * eo),
        _preenchimento(CoresJogo.poeira, 0.55 * (1 - t)),
      );
    }
    const pedras = 10;
    final gravidade = s * 1.1;
    for (var i = 0; i < pedras; i++) {
      final angulo = -math.pi * (0.08 + 0.84 * rnd.nextDouble());
      final velocidade = s * (0.45 + rnd.nextDouble() * 0.4);
      final tamanho = s * (0.03 + rnd.nextDouble() * 0.03);
      final giro = (rnd.nextDouble() - 0.5) * 8;
      final p =
          c +
          Offset(
            math.cos(angulo) * velocidade * t,
            math.sin(angulo) * velocidade * t + gravidade * t * t * 0.5,
          );
      final alpha = _envelope(t, saida: 0.3);
      canvas
        ..save()
        ..translate(p.dx, p.dy)
        ..rotate(giro * t + i);
      final path = Path();
      const lados = 5;
      for (var k = 0; k < lados; k++) {
        final a = k / lados * math.pi * 2;
        final r = tamanho * (0.75 + 0.25 * ((k * 37 + i * 11) % 7) / 6);
        final q = Offset(math.cos(a) * r, math.sin(a) * r);
        k == 0 ? path.moveTo(q.dx, q.dy) : path.lineTo(q.dx, q.dy);
      }
      path.close();
      canvas
        ..drawPath(path, _traco(CoresJogo.terraBorda, alpha, 3))
        ..drawPath(path, _preenchimento(CoresJogo.terraBase, alpha))
        ..drawCircle(
          Offset(-tamanho * 0.25, -tamanho * 0.25),
          tamanho * 0.28,
          _preenchimento(CoresJogo.terraTopo, alpha),
        )
        ..restore();
    }
  }

  void _sombra(Canvas canvas, Offset c, double s, double t, math.Random rnd) {
    final vazio = math.sin(math.pi * t);
    canvas
      ..drawCircle(
        c,
        s * 0.2 * vazio,
        _brilho(Matizes.purple.shade, 0.7 * vazio, 12),
      )
      ..drawCircle(
        c,
        s * 0.1 * vazio,
        _preenchimento(Matizes.navy.shade, 0.8 * vazio),
      );
    const fios = 9;
    final eo = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < fios; i++) {
      final inicio = (i / fios) * math.pi * 2 + rnd.nextDouble() * 0.6;
      final angulo = inicio + t * 1.8;
      final distancia = s * (0.08 + (0.24 + rnd.nextDouble() * 0.08) * eo);
      final p = c + _dir(angulo) * distancia;
      final r = s * (0.045 + rnd.nextDouble() * 0.03) * (1 - t * 0.55);
      final alpha = _envelope(t, saida: 0.45);
      canvas
        ..drawCircle(p, r * 1.5, _brilho(Matizes.purple.base, alpha * 0.6, 6))
        ..drawCircle(p, r, _preenchimento(Matizes.purple.top, alpha))
        ..drawArc(
          Rect.fromCircle(center: c, radius: distancia),
          angulo - 0.5,
          0.45,
          false,
          _traco(Matizes.purple.base, alpha * 0.8, r * 0.7),
        );
    }
  }

  void _luz(Canvas canvas, Offset c, double s, double t, math.Random rnd) {
    final eo = Curves.easeOutCubic.transform(t);
    final alpha = _envelope(t, saida: 0.45);
    canvas.drawCircle(
      c,
      s * (0.2 * (1 - t) + 0.04),
      _brilho(CoresJogo.branco, 0.9 * (1 - t), 14),
    );
    const raios = 12;
    final giro = rnd.nextDouble();
    for (var i = 0; i < raios; i++) {
      final d = _dir((i / raios + giro) * math.pi * 2);
      final longo = i.isEven;
      final r1 = s * (0.07 + 0.16 * eo);
      final r2 = r1 + s * (longo ? 0.2 : 0.12) * (1 - t * 0.4);
      canvas
        ..drawLine(
          c + d * r1,
          c + d * r2,
          _traco(Matizes.gold.edge, alpha, longo ? 7 : 5),
        )
        ..drawLine(
          c + d * r1,
          c + d * r2,
          _traco(
            longo ? Matizes.gold.top : CoresJogo.branco,
            alpha,
            longo ? 4 : 2.5,
          ),
        );
    }
    canvas.drawCircle(
      c,
      s * (0.1 + 0.32 * eo),
      _traco(Matizes.gold.top, alpha * 0.7, 3),
    );
  }

  void _neutro(Canvas canvas, Offset c, double s, double t, math.Random rnd) {
    final entrada = Curves.easeOutBack.transform((t / 0.35).clamp(0.0, 1.0));
    final escala = t < 0.35 ? entrada : 1.0 - (t - 0.35) / 0.65 * 0.25;
    final alpha = _envelope(t, saida: 0.5);
    final externo = s * 0.2 * escala;
    final interno = externo * 0.52;
    const pontas = 8;
    final giro = rnd.nextDouble() * math.pi;
    final path = Path();
    for (var k = 0; k < pontas * 2; k++) {
      final r = k.isEven
          ? externo * (0.85 + 0.15 * ((k * 13) % 5) / 4)
          : interno;
      final q = c + _dir(giro + k / (pontas * 2) * math.pi * 2) * r;
      k == 0 ? path.moveTo(q.dx, q.dy) : path.lineTo(q.dx, q.dy);
    }
    path.close();
    canvas
      ..drawPath(path, _traco(Matizes.navy.edge, alpha, 5))
      ..drawPath(path, _preenchimento(CoresJogo.branco, alpha))
      ..drawCircle(c, interno * 0.55, _preenchimento(Matizes.gold.top, alpha));
    final eo = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < 6; i++) {
      final d = _dir(giro + 0.3 + i / 6 * math.pi * 2);
      final r1 = s * (0.2 + 0.14 * eo);
      canvas.drawLine(
        c + d * r1,
        c + d * (r1 + s * 0.08 * (1 - t)),
        _traco(CoresJogo.branco, alpha, 3.5),
      );
    }
  }

  void _escudo(Canvas canvas, Offset c, double s, double t) {
    final alpha = _envelope(t, entrada: 0.18, saida: 0.4);
    final pulso = Curves.easeOutBack.transform((t / 0.35).clamp(0.0, 1.0));
    final r = s * 0.36 * (0.82 + 0.18 * pulso);
    canvas
      ..drawCircle(c, r, _preenchimento(Matizes.sky.base, 0.2 * alpha))
      ..drawCircle(c, r, _traco(Matizes.sky.edge, alpha, 6))
      ..drawCircle(c, r, _traco(Matizes.sky.top, alpha, 3))
      ..drawArc(
        Rect.fromCircle(center: c, radius: r * 0.78),
        math.pi * 1.05,
        math.pi * 0.42,
        false,
        _traco(CoresJogo.branco, alpha * 0.9, 4),
      );
    for (var i = 0; i < 4; i++) {
      final a = math.pi * 2 * (i / 4) + t * 1.4;
      final lt = (t * 1.6 - i * 0.12).clamp(0.0, 1.0);
      _desenharFaisca(
        canvas,
        c + _dir(a) * r,
        s * 0.045 * math.sin(math.pi * lt),
        CoresJogo.branco,
        Matizes.sky.edge,
        alpha,
      );
    }
  }

  void _cura(Canvas canvas, Offset c, double s, double t, math.Random rnd) {
    final brilho = math.sin(math.pi * t);
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(0, s * 0.16),
        width: s * 0.6,
        height: s * 0.16,
      ),
      _brilho(Matizes.green.top, 0.45 * brilho, 8),
    );
    for (var i = 0; i < 9; i++) {
      final x = (rnd.nextDouble() - 0.5) * s * 0.6;
      final atraso = i / 9 * 0.4;
      final lt = ((t - atraso) / 0.6).clamp(0.0, 1.0);
      if (lt <= 0 || lt >= 1) {
        continue;
      }
      final p =
          c + Offset(x, s * 0.16 - s * 0.42 * Curves.easeOut.transform(lt));
      final alpha = _envelope(lt, entrada: 0.15, saida: 0.4);
      if (i % 3 == 2) {
        _desenharFaisca(
          canvas,
          p,
          s * 0.035,
          CoresJogo.branco,
          Matizes.green.edge,
          alpha,
        );
        continue;
      }
      final braco = s * (0.028 + rnd.nextDouble() * 0.012);
      final espessura = braco * 0.72;
      final cruz = Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: p, width: braco * 2.4, height: espessura),
            Radius.circular(espessura / 2),
          ),
        )
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: p, width: espessura, height: braco * 2.4),
            Radius.circular(espessura / 2),
          ),
        );
      canvas
        ..drawPath(cruz, _traco(Matizes.green.edge, alpha, 3))
        ..drawPath(cruz, _preenchimento(Matizes.green.top, alpha));
    }
  }

  void _poeiraChao(
    Canvas canvas,
    Offset c,
    double s,
    double t,
    math.Random rnd,
  ) {
    final eo = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < 8; i++) {
      final lado = i.isEven ? 1.0 : -1.0;
      final alcance = s * (0.08 + 0.12 * (i ~/ 2) / 3 + 0.22 * eo);
      final p =
          c +
          Offset(
            lado * alcance,
            -s * 0.05 * math.sin(math.pi * eo) * (1 + (i ~/ 2) * 0.3),
          );
      final r = s * (0.04 + rnd.nextDouble() * 0.03) * (0.7 + eo * 0.6);
      final alpha = 0.85 * (1 - t);
      canvas
        ..drawCircle(p, r + 2, _preenchimento(CoresJogo.terraTopo, alpha * 0.5))
        ..drawCircle(p, r, _preenchimento(CoresJogo.poeira, alpha));
    }
  }

  void _domar(Canvas canvas, Offset c, double s, double t, math.Random rnd) {
    final eo = Curves.easeOutCubic.transform(t);
    final alpha = _envelope(t, saida: 0.4);
    canvas
      ..drawCircle(
        c,
        s * 0.22 * (1 - t * 0.6),
        _brilho(Matizes.gold.top, 0.8 * (1 - t), 16),
      )
      ..drawCircle(
        c,
        s * (0.1 + 0.34 * eo),
        _traco(Matizes.gold.edge, alpha * 0.7, 6),
      )
      ..drawCircle(
        c,
        s * (0.1 + 0.34 * eo),
        _traco(Matizes.gold.top, alpha, 3),
      );
    const faiscas = 10;
    final giro = rnd.nextDouble();
    for (var i = 0; i < faiscas; i++) {
      final a = (i / faiscas + giro) * math.pi * 2 + t * 2.2;
      final d = s * (0.08 + (0.24 + (i % 3) * 0.05) * eo);
      final r =
          s * (0.03 + (i % 2) * 0.02) * (0.4 + 0.6 * math.sin(math.pi * t));
      _desenharFaisca(
        canvas,
        c + _dir(a) * d,
        r,
        Matizes.gold.top,
        Matizes.gold.edge,
        alpha,
      );
    }
  }

  void _fumaca(Canvas canvas, Offset c, double s, double t, math.Random rnd) {
    final eo = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < 7; i++) {
      final a = -math.pi * (0.1 + 0.8 * rnd.nextDouble());
      final p = c + _dir(a) * s * 0.2 * eo + Offset(0, -s * 0.06 * t);
      final r = s * (0.05 + rnd.nextDouble() * 0.04) * (0.6 + eo * 0.7);
      final alpha = 0.8 * (1 - t);
      canvas
        ..drawCircle(p, r + 2, _preenchimento(Matizes.cloud.shade, alpha * 0.6))
        ..drawCircle(p, r, _preenchimento(Matizes.cloud.base, alpha));
    }
  }

  @override
  bool shouldRepaint(covariant PintorEfeitoArena oldDelegate) =>
      oldDelegate.progresso != progresso ||
      oldDelegate.tipo != tipo ||
      oldDelegate.semente != semente ||
      oldDelegate.forte != forte;
}
