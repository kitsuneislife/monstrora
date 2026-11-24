import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';

/// Fileira de estrelas de criatividade acendendo uma a uma com efeito pop.
class Estrelas extends StatefulWidget {
  /// Cria a exibição de [total] estrelas com [criatividade] acesas.
  const Estrelas({
    super.key,
    required this.criatividade,
    this.total = Regras.criatividadeMax,
    this.tamanho = 32,
    this.reduzirMovimento,
  });

  /// Quantidade de estrelas acesas (limitada entre 0 e [total]).
  final int criatividade;

  /// Total de estrelas exibidas na fileira.
  final int total;

  /// Tamanho de cada ícone de estrela em pontos lógicos.
  final double tamanho;

  /// Sobrescreve a preferência global de reduzir movimento quando informado.
  final bool? reduzirMovimento;

  @override
  State<Estrelas> createState() => _EstrelasState();
}

class _EstrelasState extends State<Estrelas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduzirMovimento = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: Tempos.pop * 4);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sincronizarMovimento();
  }

  void _sincronizarMovimento() {
    _reduzirMovimento = reduzirMovimento(
      context,
      preferencia: widget.reduzirMovimento,
    );
    if (_reduzirMovimento) {
      _controller.stop();
      _controller.value = 1.0;
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant Estrelas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reduzirMovimento != widget.reduzirMovimento) {
      _sincronizarMovimento();
    }
    if (oldWidget.criatividade != widget.criatividade ||
        oldWidget.total != widget.total) {
      if (_reduzirMovimento) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _estrelaApagada() {
    return Opacity(
      opacity: 0.28,
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(
          Matizes.desabilitado.edge,
          BlendMode.srcIn,
        ),
        child: Icone(NomeIcone.criatividade, tamanho: widget.tamanho),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalSeguro = math.max(1, widget.total);
    final nota = widget.criatividade.clamp(0, totalSeguro);

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: 'Criatividade: $nota de $totalSeguro estrelas',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < totalSeguro; i++) ...[
            if (i > 0) const SizedBox(width: Espaco.s2),
            if (i >= nota)
              _estrelaApagada()
            else
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  if (_reduzirMovimento) {
                    return child!;
                  }
                  final inicio = (i / totalSeguro) * 0.65;
                  final fim = math.min(1.0, inicio + 0.35);
                  final t = Interval(
                    inicio,
                    fim,
                    curve: Curves.easeOutBack,
                  ).transform(_controller.value);
                  if (t <= 0) {
                    return _estrelaApagada();
                  }
                  return Transform.scale(scale: t, child: child);
                },
                child: Icone(NomeIcone.criatividade, tamanho: widget.tamanho),
              ),
          ],
        ],
      ),
    );
  }
}
