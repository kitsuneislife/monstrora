import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';

/// Calcula o centro em coordenadas locais de uma sala na grade do mapa.
Offset centroDaSala({
  required int andar,
  required int coluna,
  required double largura,
  required double alturaAndar,
  int totalAndares = Regras.totalAndares,
}) {
  final linha = totalAndares - andar;
  final y = linha * alturaAndar + alturaAndar / 2;
  final larguraColuna = largura / Regras.colunasMapa;
  final x = larguraColuna * (coluna + 0.5);
  return Offset(x, y);
}

/// Camada vetorial que desenha as ligações entre as salas conectadas do mapa.
class LinhasMapa extends StatelessWidget {
  /// Cria o pintor das ligações do [mapa] destacando conexões alcançáveis.
  const LinhasMapa({
    super.key,
    required this.mapa,
    required this.salaAtual,
    required this.salasAlcancaveis,
    required this.alturaAndar,
  });

  /// Mapa completo com todas as salas e suas ligações.
  final Mapa mapa;

  /// Sala onde o herói está posicionado, ou `null` no início da descida.
  final Sala? salaAtual;

  /// Salas que o jogador pode alcançar no próximo passo.
  final List<Sala> salasAlcancaveis;

  /// Altura vertical reservada para cada andar da grade.
  final double alturaAndar;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _LinhasMapaPainter(
        mapa: mapa,
        salaAtual: salaAtual,
        salasAlcancaveis: salasAlcancaveis,
        alturaAndar: alturaAndar,
      ),
    );
  }
}

class _LinhasMapaPainter extends CustomPainter {
  const _LinhasMapaPainter({
    required this.mapa,
    required this.salaAtual,
    required this.salasAlcancaveis,
    required this.alturaAndar,
  });

  final Mapa mapa;
  final Sala? salaAtual;
  final List<Sala> salasAlcancaveis;
  final double alturaAndar;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final paintPadrao = Paint()
      ..color = Papel.paper4.withValues(alpha: 0.35)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final paintFeita = Paint()
      ..color = Papel.tinta3
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final paintAlcancavel = Paint()
      ..color = Matizes.sky.top
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final origem in mapa.salas) {
      final p1 = centroDaSala(
        andar: origem.andar,
        coluna: origem.coluna,
        largura: size.width,
        alturaAndar: alturaAndar,
      );

      for (final colunaDestino in origem.ligacoes) {
        final destino = mapa.salaEm(origem.andar + 1, colunaDestino);
        if (destino == null) {
          continue;
        }

        final p2 = centroDaSala(
          andar: destino.andar,
          coluna: destino.coluna,
          largura: size.width,
          alturaAndar: alturaAndar,
        );

        final ehProximaRota =
            salaAtual != null &&
            origem.andar == salaAtual!.andar &&
            origem.coluna == salaAtual!.coluna &&
            salasAlcancaveis.any(
              (s) => s.andar == destino.andar && s.coluna == destino.coluna,
            );

        final Paint pincel;
        if (ehProximaRota) {
          pincel = paintAlcancavel;
        } else if (origem.resolvida && destino.resolvida) {
          pincel = paintFeita;
        } else {
          pincel = paintPadrao;
        }

        canvas.drawLine(p1, p2, pincel);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LinhasMapaPainter oldDelegate) {
    return oldDelegate.mapa != mapa ||
        oldDelegate.salaAtual != salaAtual ||
        oldDelegate.alturaAndar != alturaAndar ||
        !_listasIguais(oldDelegate.salasAlcancaveis, salasAlcancaveis);
  }

  static bool _listasIguais(List<Sala> a, List<Sala> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
