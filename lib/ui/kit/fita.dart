import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';

Path _caminhoFita(Size size, double entalhe) {
  if (size.isEmpty) return Path();
  final recuo = math.min(entalhe, size.width * 0.25);
  final meioY = size.height / 2;
  return Path()
    ..moveTo(0, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width - recuo, meioY)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..lineTo(recuo, meioY)
    ..close();
}

/// Fita decorativa com pontas recortadas em V, gradiente do [matiz] e texto contornado.
class Fita extends StatelessWidget {
  /// Cria uma fita com rótulo centralizado em [TextoContornado].
  const Fita(
    this.texto, {
    super.key,
    required this.matiz,
    this.tamanhoFonte = 16,
  });

  /// Rótulo exibido na fita.
  final String texto;

  /// Paleta de cores que define gradiente, borda, sombra e contorno do texto.
  final Matiz matiz;

  /// Tamanho base da fonte aplicada ao [TextoContornado].
  final double tamanhoFonte;

  @override
  Widget build(BuildContext context) {
    final entalhe = math.max(8.0, tamanhoFonte * 0.65);
    const larguraBorda = Contornos.md;
    const meioContorno = larguraBorda / 2;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        meioContorno,
        meioContorno,
        meioContorno,
        meioContorno + Lip.sm,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _PintorFita(
                cor: matiz.edge,
                entalhe: entalhe,
                larguraBorda: larguraBorda,
                deslocamentoY: Lip.sm,
                preencher: true,
              ),
            ),
          ),
          ClipPath(
            clipper: _RecorteFita(entalhe: entalhe),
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
                alignment: Alignment.center,
                children: [
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: Espaco.s1,
                    child: ColoredBox(color: CoresJogo.brilhoTopo),
                  ),
                  const Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: Espaco.s1,
                    child: ColoredBox(color: CoresJogo.sombraBase),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: entalhe + Espaco.s4,
                      vertical: Espaco.s2,
                    ),
                    child: TextoContornado(
                      texto,
                      contorno: matiz.edge,
                      tamanho: tamanhoFonte,
                      alinhamento: TextAlign.center,
                      maxLinhas: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _PintorFita(
                  cor: matiz.edge,
                  entalhe: entalhe,
                  larguraBorda: larguraBorda,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecorteFita extends CustomClipper<Path> {
  const _RecorteFita({required this.entalhe});

  final double entalhe;

  @override
  Path getClip(Size size) => _caminhoFita(size, entalhe);

  @override
  bool shouldReclip(covariant _RecorteFita oldClipper) {
    return oldClipper.entalhe != entalhe;
  }
}

class _PintorFita extends CustomPainter {
  const _PintorFita({
    required this.cor,
    required this.entalhe,
    required this.larguraBorda,
    this.deslocamentoY = 0,
    this.preencher = false,
  });

  final Color cor;
  final double entalhe;
  final double larguraBorda;
  final double deslocamentoY;
  final bool preencher;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final caminhoBase = _caminhoFita(size, entalhe);
    final caminho = deslocamentoY == 0
        ? caminhoBase
        : caminhoBase.shift(Offset(0, deslocamentoY));

    if (preencher) {
      canvas.drawPath(
        caminho,
        Paint()
          ..style = PaintingStyle.fill
          ..color = cor,
      );
    }

    canvas.drawPath(
      caminho,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = larguraBorda
        ..strokeJoin = StrokeJoin.round
        ..color = cor,
    );
  }

  @override
  bool shouldRepaint(covariant _PintorFita oldDelegate) {
    return oldDelegate.cor != cor ||
        oldDelegate.entalhe != entalhe ||
        oldDelegate.larguraBorda != larguraBorda ||
        oldDelegate.deslocamentoY != deslocamentoY ||
        oldDelegate.preencher != preencher;
  }
}
