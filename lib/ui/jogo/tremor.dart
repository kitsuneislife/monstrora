import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tempos.dart';

/// Controlador imperativo para disparar tremidas de tela no widget [Tremor].
class ControladorTremor extends ChangeNotifier {
  double _amplitude = 0;
  Duration _duracao = Tempos.squash;
  int _contador = 0;

  /// Amplitude (em px) da última tremida solicitada.
  double get amplitude => _amplitude;

  /// Duração da última tremida solicitada.
  Duration get duracao => _duracao;

  /// Quantidade de tremidas disparadas desde a criação do controlador.
  int get contador => _contador;

  /// Dispara uma tremida horizontal com [amplitude] em pixels por [duracao].
  void tremer({required double amplitude, required Duration duracao}) {
    _amplitude = amplitude;
    _duracao = duracao;
    _contador++;
    notifyListeners();
  }
}

/// Aplica deslocamento horizontal amortecido ao [child] quando acionado por
/// [controlador].
///
/// Quando [reduzirMovimento] está ativo, mantém o deslocamento em [Offset.zero].
class Tremor extends StatefulWidget {
  /// Cria um envoltório de tremida conectado a [controlador].
  const Tremor({
    super.key,
    required this.controlador,
    required this.child,
    this.reduzirMovimentoOverride,
  });

  /// Amplitude padrão para golpe normal (6 px).
  static const double amplitudeGolpe = 6;

  /// Amplitude padrão para golpe crítico e troca de fase do chefe (12 px).
  static const double amplitudeCritico = 12;

  /// Controlador que aciona a animação de tremida.
  final ControladorTremor controlador;

  /// Subárvore que sofre o deslocamento.
  final Widget child;

  /// Sobrescrita opcional para testes ou contextos sem `ProviderScope`.
  final bool? reduzirMovimentoOverride;

  @override
  State<Tremor> createState() => _TremorState();
}

class _TremorState extends State<Tremor> with SingleTickerProviderStateMixin {
  static const double _oscilacoes = 5;
  static const double _fatorAmortecimento = 0.7;

  late final AnimationController _controller;
  double _amplitudeAtual = 0;
  bool _reduzir = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: Tempos.squash);
    widget.controlador.addListener(_aoTremer);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduzir = widget.reduzirMovimentoOverride ?? reduzirMovimento(context);
    if (_reduzir && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void didUpdateWidget(covariant Tremor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controlador != widget.controlador) {
      oldWidget.controlador.removeListener(_aoTremer);
      widget.controlador.addListener(_aoTremer);
    }
    if (oldWidget.reduzirMovimentoOverride != widget.reduzirMovimentoOverride) {
      _reduzir = widget.reduzirMovimentoOverride ?? reduzirMovimento(context);
      if (_reduzir && _controller.isAnimating) {
        _controller.stop();
        _controller.value = 0;
      }
    }
  }

  @override
  void dispose() {
    widget.controlador.removeListener(_aoTremer);
    _controller.dispose();
    super.dispose();
  }

  void _aoTremer() {
    if (!mounted) {
      return;
    }
    _reduzir = widget.reduzirMovimentoOverride ?? reduzirMovimento(context);
    _amplitudeAtual = widget.controlador.amplitude;
    if (_reduzir || _amplitudeAtual <= 0) {
      _controller.stop();
      _controller.value = 0;
      return;
    }
    _controller.duration = widget.controlador.duracao;
    _controller.forward(from: 0);
  }

  Offset _calcularOffset() {
    if (_reduzir || !_controller.isAnimating || _amplitudeAtual <= 0) {
      return Offset.zero;
    }
    final t = _controller.value;
    final decaimento = 1.0 - t * _fatorAmortecimento;
    final dx =
        math.sin(t * math.pi * _oscilacoes) * _amplitudeAtual * decaimento;
    return Offset(dx, 0);
  }

  @override
  Widget build(BuildContext context) {
    _reduzir = widget.reduzirMovimentoOverride ?? reduzirMovimento(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(offset: _calcularOffset(), child: child);
      },
      child: widget.child,
    );
  }
}
