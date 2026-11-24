import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';

/// Barra de vida ou progresso no estilo Stud UI com rastro de dano e marcas.
///
/// Exibe valores limitados entre `0` e [maximo]. Ao diminuir, o preenchimento
/// principal cai em [Tempos.barraValor] e o rastro claro cai em seguida em
/// [Tempos.barraRastro]; ao aumentar, ambos sobem juntos diretamente em
/// [Tempos.barraValor].
class BarraStatus extends StatefulWidget {
  /// Cria uma barra de status com matiz, rótulo semântico e marcas opcionais.
  const BarraStatus({
    super.key,
    required this.valor,
    required this.maximo,
    this.matiz = Matizes.red,
    this.rotulo = 'Vida',
    this.marcas = const [],
  });

  /// Valor atual exibido na barra (limitado entre `0` e [maximo]).
  final int valor;

  /// Valor máximo de referência da barra.
  final int maximo;

  /// Paleta visual aplicada às bordas, gradiente, rastro e contorno do texto.
  final Matiz matiz;

  /// Rótulo descritivo usado na semântica de acessibilidade.
  final String rotulo;

  /// Frações normalizadas em `(0, 1)` onde são desenhadas linhas verticais.
  final List<double> marcas;

  @override
  State<BarraStatus> createState() => _BarraStatusState();
}

class _BarraStatusState extends State<BarraStatus>
    with SingleTickerProviderStateMixin {
  static const double _alturaMinima = 34.0;
  static const double _tamanhoTexto = 16.0;
  static final double _fracaoDivisaoQueda =
      Tempos.barraValor.inMicroseconds /
      (Tempos.barraValor + Tempos.barraRastro).inMicroseconds;

  late final AnimationController _controlador;
  late double _inicioValor;
  late double _inicioRastro;
  late double _alvo;
  bool _ehQueda = false;

  static int _maximoSeguro(int maximo) => maximo > 0 ? maximo : 0;

  static int _valorLimitado(int valor, int maximo) {
    final maxSeguro = _maximoSeguro(maximo);
    if (maxSeguro == 0) {
      return 0;
    }
    return valor.clamp(0, maxSeguro);
  }

  static double _fracaoDe(int valor, int maximo) {
    final maxSeguro = _maximoSeguro(maximo);
    if (maxSeguro == 0) {
      return 0.0;
    }
    return _valorLimitado(valor, maxSeguro) / maxSeguro;
  }

  static double _interpolar(double inicio, double fim, double t) {
    return inicio + (fim - inicio) * t;
  }

  @override
  void initState() {
    super.initState();
    _alvo = _fracaoDe(widget.valor, widget.maximo);
    _inicioValor = _alvo;
    _inicioRastro = _alvo;
    _controlador = AnimationController(
      vsync: this,
      duration: Tempos.barraValor,
    );
  }

  @override
  void didUpdateWidget(covariant BarraStatus oldWidget) {
    super.didUpdateWidget(oldWidget);
    final novaFracao = _fracaoDe(widget.valor, widget.maximo);
    if (novaFracao == _alvo) {
      return;
    }

    final animacoesDesligadas = reduzirMovimento(context);
    if (animacoesDesligadas) {
      _controlador.stop();
      _ehQueda = false;
      _inicioValor = novaFracao;
      _inicioRastro = novaFracao;
      _alvo = novaFracao;
      _controlador.value = 1.0;
      return;
    }

    _inicioValor = _fracaoValorAtual();
    _inicioRastro = _fracaoRastroAtual();
    _ehQueda = novaFracao < _alvo;
    _alvo = novaFracao;
    _controlador.duration = _ehQueda
        ? Tempos.barraValor + Tempos.barraRastro
        : Tempos.barraValor;
    _controlador.forward(from: 0.0);
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  double _fracaoValorAtual() {
    final t = _controlador.value;
    if (!_ehQueda) {
      final progresso = Curves.easeOutCubic.transform(t);
      return _interpolar(_inicioValor, _alvo, progresso);
    }
    if (t >= _fracaoDivisaoQueda) {
      return _alvo;
    }
    final progressoLocal = (t / _fracaoDivisaoQueda).clamp(0.0, 1.0);
    final progresso = Curves.easeOutCubic.transform(progressoLocal);
    return _interpolar(_inicioValor, _alvo, progresso);
  }

  double _fracaoRastroAtual() {
    final t = _controlador.value;
    if (!_ehQueda) {
      final progresso = Curves.easeOutCubic.transform(t);
      return _interpolar(_inicioRastro, _alvo, progresso);
    }
    if (t <= _fracaoDivisaoQueda) {
      return _inicioRastro;
    }
    final progressoLocal =
        ((t - _fracaoDivisaoQueda) / (1.0 - _fracaoDivisaoQueda)).clamp(
          0.0,
          1.0,
        );
    final progresso = Curves.easeOutCubic.transform(progressoLocal);
    return _interpolar(_inicioRastro, _alvo, progresso);
  }

  @override
  Widget build(BuildContext context) {
    final maxSeguro = _maximoSeguro(widget.maximo);
    final valorAtual = _valorLimitado(widget.valor, widget.maximo);
    final textoValor = '$valorAtual / $maxSeguro';
    final raioInterno = Raios.md - Contornos.md;

    return Semantics(
      label: '${widget.rotulo}: $valorAtual de $maxSeguro',
      container: true,
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(
          minWidth: double.infinity,
          minHeight: _alturaMinima,
        ),
        decoration: BoxDecoration(
          color: Papel.paper3,
          borderRadius: BorderRadius.circular(Raios.md),
          border: Border.all(color: widget.matiz.edge, width: Contornos.md),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(raioInterno),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _controlador,
                  builder: (context, _) {
                    final fracaoRastro = _fracaoRastroAtual().clamp(0.0, 1.0);
                    final fracaoValor = _fracaoValorAtual().clamp(0.0, 1.0);
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        _FaixaProgresso(
                          fracao: fracaoRastro,
                          child: ColoredBox(color: widget.matiz.top),
                        ),
                        _FaixaProgresso(
                          fracao: fracaoValor,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  widget.matiz.top,
                                  widget.matiz.base,
                                  widget.matiz.bottom,
                                ],
                                stops: const [0.0, 0.5, 1.0],
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              if (widget.marcas.isNotEmpty)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MarcasPainter(
                      marcas: widget.marcas,
                      cor: widget.matiz.edge,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Espaco.s3,
                  vertical: Espaco.s1,
                ),
                child: TextoContornado(
                  textoValor,
                  contorno: widget.matiz.edge,
                  tamanho: _tamanhoTexto,
                  maxLinhas: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaixaProgresso extends StatelessWidget {
  const _FaixaProgresso({required this.fracao, required this.child});

  final double fracao;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: fracao,
        heightFactor: 1.0,
        child: fracao > 0.0 ? child : const SizedBox.shrink(),
      ),
    );
  }
}

class _MarcasPainter extends CustomPainter {
  const _MarcasPainter({required this.marcas, required this.cor});

  final List<double> marcas;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    if (marcas.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }

    final paint = Paint()
      ..color = cor
      ..strokeWidth = Contornos.sm
      ..style = PaintingStyle.stroke;

    for (final fracao in marcas) {
      if (!fracao.isFinite || fracao <= 0.0 || fracao >= 1.0) {
        continue;
      }
      final x = size.width * fracao;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MarcasPainter oldDelegate) {
    if (oldDelegate.cor != cor || oldDelegate.marcas.length != marcas.length) {
      return true;
    }
    for (var i = 0; i < marcas.length; i++) {
      if (oldDelegate.marcas[i] != marcas[i]) {
        return true;
      }
    }
    return false;
  }
}
