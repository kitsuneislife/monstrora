import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';

/// Estilo visual de um número flutuante de combate.
enum TipoNumeroDano {
  /// Dano comum aplicado ao monstro (`-valor` em branco com contorno vermelho).
  dano,

  /// Dano crítico (`-valor` maior em ouro).
  critico,

  /// Cura ou recuperação de vida (`+valor` em verde).
  cura,
}

/// Número flutuante que sobe 40 px ao longo de [Tempos.numeroSobe] e some ao final.
///
/// Quando [reduzirMovimento] está ativo, permanece parado sem deslocamento
/// vertical pelo mesmo intervalo.
class NumeroDano extends StatefulWidget {
  /// Cria um número flutuante para exibir [valor] com o estilo de [tipo].
  const NumeroDano({
    super.key,
    required this.valor,
    this.tipo = TipoNumeroDano.dano,
    this.aoConcluir,
    this.reduzirMovimentoOverride,
  });

  /// Deslocamento vertical total (em px) durante a subida.
  static const double deslocamentoSubida = 40;

  /// Tamanho da fonte para dano normal e cura.
  static const double tamanhoNormal = 24;

  /// Tamanho da fonte para dano crítico.
  static const double tamanhoCritico = 34;

  /// Quantidade numérica exibida (sempre formatada com sinal `-` ou `+`).
  final int valor;

  /// Categoria visual do número.
  final TipoNumeroDano tipo;

  /// Callback disparado quando a animação termina.
  final VoidCallback? aoConcluir;

  /// Sobrescrita opcional para testes ou contextos sem `ProviderScope`.
  final bool? reduzirMovimentoOverride;

  @override
  State<NumeroDano> createState() => _NumeroDanoState();
}

class _NumeroDanoState extends State<NumeroDano>
    with SingleTickerProviderStateMixin {
  static const double _inicioFade = 0.65;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: Tempos.numeroSobe)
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

  String get _textoFormatado => switch (widget.tipo) {
    TipoNumeroDano.cura => '+${widget.valor}',
    TipoNumeroDano.dano || TipoNumeroDano.critico => '-${widget.valor}',
  };

  Color get _corTexto => switch (widget.tipo) {
    TipoNumeroDano.dano => CoresJogo.branco,
    TipoNumeroDano.critico => Matizes.gold.base,
    TipoNumeroDano.cura => Matizes.green.base,
  };

  Color get _corContorno => switch (widget.tipo) {
    TipoNumeroDano.dano => Matizes.red.edge,
    TipoNumeroDano.critico => Matizes.gold.edge,
    TipoNumeroDano.cura => Matizes.green.edge,
  };

  double get _tamanhoFonte => widget.tipo == TipoNumeroDano.critico
      ? NumeroDano.tamanhoCritico
      : NumeroDano.tamanhoNormal;

  @override
  Widget build(BuildContext context) {
    final reduzir =
        widget.reduzirMovimentoOverride ?? reduzirMovimento(context);
    final texto = TextoContornado(
      _textoFormatado,
      cor: _corTexto,
      contorno: _corContorno,
      tamanho: _tamanhoFonte,
      maxLinhas: 1,
    );

    return RepaintBoundary(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = _controller.value;
            final dy = reduzir
                ? 0.0
                : -NumeroDano.deslocamentoSubida * Curves.easeOut.transform(t);
            final opacidade = reduzir
                ? (t < 1.0 ? 1.0 : 0.0)
                : (t <= _inicioFade
                      ? 1.0
                      : (1.0 - (t - _inicioFade) / (1.0 - _inicioFade)).clamp(
                          0.0,
                          1.0,
                        ));
            return Transform.translate(
              offset: Offset(0, dy),
              child: Opacity(opacity: opacidade, child: child),
            );
          },
          child: texto,
        ),
      ),
    );
  }
}
