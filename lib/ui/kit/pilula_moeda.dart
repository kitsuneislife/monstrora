import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';

/// Pílula navy exibindo a quantidade de ouro do jogador no HUD.
///
/// Mostra o ícone de moeda e o valor formatado com separador de milhar em
/// ponto. Quando [valor] aumenta, executa um pulinho de escala e conta os
/// dígitos suavemente ao longo de [Tempos.puloMoeda]. Expõe [chaveAlvo] como
/// destino global para animações de moedas voadoras.
class PilulaMoeda extends StatefulWidget {
  /// Cria uma pílula de moeda para exibir [valor].
  const PilulaMoeda({super.key, required this.valor, this.chaveAlvo});

  /// Quantidade de ouro exibida na pílula.
  final int valor;

  /// Chave global opcional anexada ao contêiner da pílula para localizar seu
  /// centro na tela.
  final GlobalKey? chaveAlvo;

  /// Formata [valor] com separador de milhar em ponto (ex.: `1280` → `'1.280'`).
  static String formatarValor(int valor) {
    final negativo = valor < 0;
    final bruto = valor.toString();
    final digitos = negativo ? bruto.substring(1) : bruto;
    final buffer = StringBuffer();
    for (var i = 0; i < digitos.length; i++) {
      if (i > 0 && (digitos.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digitos[i]);
    }
    return negativo ? '-$buffer' : buffer.toString();
  }

  /// Calcula o centro global do render box ligado a [chave], ou `null` se
  /// ainda não estiver montado com tamanho válido.
  static Offset? centroDoAlvo(GlobalKey chave) {
    final objeto = chave.currentContext?.findRenderObject();
    if (objeto is! RenderBox || !objeto.hasSize || !objeto.attached) {
      return null;
    }
    return objeto.localToGlobal(objeto.size.center(Offset.zero));
  }

  @override
  PilulaMoedaState createState() => PilulaMoedaState();
}

/// Estado de [PilulaMoeda] responsável pela animação de pulo, contagem e chave
/// de destino do alvo.
class PilulaMoedaState extends State<PilulaMoeda>
    with SingleTickerProviderStateMixin {
  static const double _tamanhoIcone = 22;
  static const double _tamanhoTexto = 18;
  static const double _escalaPico = 1.15;

  final GlobalKey _chaveInterna = GlobalKey();
  late final AnimationController _controller;
  late final Animation<double> _escala;

  late int _valorInicial;
  late int _valorFinal;
  bool _animacoesDesabilitadas = false;

  /// Chave global efetivamente anexada ao contêiner da pílula.
  GlobalKey get chaveAlvoEfetiva => widget.chaveAlvo ?? _chaveInterna;

  /// Retorna o centro global da pílula para direcionar moedas voadoras.
  Offset? centroAlvoGlobal() => PilulaMoeda.centroDoAlvo(chaveAlvoEfetiva);

  @override
  void initState() {
    super.initState();
    _valorInicial = widget.valor;
    _valorFinal = widget.valor;
    _controller = AnimationController(vsync: this, duration: Tempos.puloMoeda);
    _escala = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: _escalaPico,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: _escalaPico,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
    ]).animate(_controller);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animacoesDesabilitadas = reduzirMovimento(context);
  }

  @override
  void didUpdateWidget(covariant PilulaMoeda oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.valor == oldWidget.valor) {
      return;
    }
    if (widget.valor > oldWidget.valor && !_animacoesDesabilitadas) {
      _valorInicial = _calcularValorExibido();
      _valorFinal = widget.valor;
      _controller.forward(from: 0);
      return;
    }
    _controller.stop();
    _controller.value = 0;
    _valorInicial = widget.valor;
    _valorFinal = widget.valor;
  }

  int _calcularValorExibido() {
    if (!_controller.isAnimating &&
        _controller.status == AnimationStatus.dismissed) {
      return _valorFinal;
    }
    final progresso = Curves.easeOut.transform(_controller.value);
    return (_valorInicial + (_valorFinal - _valorInicial) * progresso).round();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rotuloSemantico = 'Ouro: ${PilulaMoeda.formatarValor(widget.valor)}';

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: rotuloSemantico,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, icone) {
          final escala = _animacoesDesabilitadas ? 1.0 : _escala.value;
          final valorExibido = _calcularValorExibido();

          return Transform.scale(
            scale: escala,
            child: Container(
              key: chaveAlvoEfetiva,
              padding: const EdgeInsets.symmetric(
                horizontal: Espaco.s3,
                vertical: Espaco.s1,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Raios.pill),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Matizes.navy.top,
                    Matizes.navy.base,
                    Matizes.navy.bottom,
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
                border: Border.all(
                  color: Matizes.navy.edge,
                  width: Contornos.md,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Matizes.navy.edge,
                    offset: const Offset(0, Lip.sm),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icone!,
                  const SizedBox(width: Espaco.s2),
                  TextoContornado(
                    PilulaMoeda.formatarValor(valorExibido),
                    contorno: Matizes.navy.edge,
                    tamanho: _tamanhoTexto,
                    maxLinhas: 1,
                  ),
                ],
              ),
            ),
          );
        },
        child: const Icone(NomeIcone.ouro, tamanho: _tamanhoIcone),
      ),
    );
  }
}
