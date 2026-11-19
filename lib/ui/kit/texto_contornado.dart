import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/tema.dart';

/// Texto em fonte display (Fredoka 700) com contorno arredondado e sombra rígida.
///
/// Usa dois [Text] empilhados: o inferior desenha o traço de contorno com
/// [Paint] em cache para evitar realocações quando tamanho e cor não mudam, e o
/// superior preenche o texto com sombra de 2 px. Limita a escala de fonte do
/// sistema a no máximo 1,3×.
class TextoContornado extends StatefulWidget {
  /// Cria um texto contornado com a cor de contorno obrigatória.
  const TextoContornado(
    this.texto, {
    super.key,
    required this.contorno,
    this.tamanho = 20,
    this.cor = CoresJogo.branco,
    this.alinhamento,
    this.maxLinhas,
    this.overflow,
  });

  /// Conteúdo textual exibido.
  final String texto;

  /// Cor do traço de contorno e da sombra inferior.
  final Color contorno;

  /// Tamanho da fonte em pontos lógicos antes da escala de acessibilidade.
  final double tamanho;

  /// Cor de preenchimento do texto principal.
  final Color cor;

  /// Alinhamento horizontal opcional do texto.
  final TextAlign? alinhamento;

  /// Limite máximo de linhas antes de aplicar [overflow].
  final int? maxLinhas;

  /// Comportamento ao ultrapassar os limites de largura ou [maxLinhas].
  final TextOverflow? overflow;

  @override
  State<TextoContornado> createState() => _TextoContornadoState();
}

class _TextoContornadoState extends State<TextoContornado> {
  static const double _fatorContorno = 0.16 * 2;
  static const double _escalaMaxima = 1.3;
  static const Offset _deslocamentoSombra = Offset(0, 2);

  late Paint _paintContorno;
  late TextStyle _estiloContorno;
  late TextStyle _estiloPreenchimento;

  @override
  void initState() {
    super.initState();
    _atualizarContornoEEstilos();
  }

  @override
  void didUpdateWidget(covariant TextoContornado oldWidget) {
    super.didUpdateWidget(oldWidget);
    final mudouContornoOuTamanho =
        oldWidget.tamanho != widget.tamanho ||
        oldWidget.contorno != widget.contorno;
    if (mudouContornoOuTamanho) {
      _atualizarContornoEEstilos();
      return;
    }
    if (oldWidget.cor != widget.cor) {
      _estiloPreenchimento = _criarEstiloPreenchimento();
    }
  }

  void _atualizarContornoEEstilos() {
    // Recria o Paint apenas quando tamanho ou contorno mudam, pois Paint usa
    // igualdade por referência em TextStyle e alocaria objeto nativo por build.
    _paintContorno = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = widget.tamanho * _fatorContorno
      ..color = widget.contorno;

    _estiloContorno = TextStyle(
      fontFamily: Fontes.display,
      fontSize: widget.tamanho,
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.none,
      foreground: _paintContorno,
    );

    _estiloPreenchimento = _criarEstiloPreenchimento();
  }

  TextStyle _criarEstiloPreenchimento() {
    return TextStyle(
      fontFamily: Fontes.display,
      fontSize: widget.tamanho,
      fontWeight: FontWeight.w700,
      color: widget.cor,
      decoration: TextDecoration.none,
      shadows: [Shadow(offset: _deslocamentoSombra, color: widget.contorno)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final escala = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: _escalaMaxima);

    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        ExcludeSemantics(
          child: Text(
            widget.texto,
            style: _estiloContorno,
            textAlign: widget.alinhamento,
            maxLines: widget.maxLinhas,
            overflow: widget.overflow,
            textScaler: escala,
          ),
        ),
        Text(
          widget.texto,
          style: _estiloPreenchimento,
          textAlign: widget.alinhamento,
          maxLines: widget.maxLinhas,
          overflow: widget.overflow,
          textScaler: escala,
        ),
      ],
    );
  }
}
