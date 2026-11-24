import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/tema.dart' hide Raios;
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/servicos/sons.dart';
import 'package:masmorra_viva/ui/jogo/raios.dart';
import 'package:masmorra_viva/ui/kit/fita.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';

/// Retorna a paleta visual associada à [raridade] definida em `tema.dart`.
CorRaridade corDaRaridade(Raridade raridade) {
  return switch (raridade) {
    Raridade.comum => Raridades.comum,
    Raridade.incomum => Raridades.incomum,
    Raridade.raro => Raridades.raro,
    Raridade.epico => Raridades.epico,
    Raridade.lendario => Raridades.lendario,
  };
}

/// Duração da cerimônia de revelação para cada [raridade].
Duration duracaoRevelacao(Raridade raridade) {
  return switch (raridade) {
    Raridade.comum || Raridade.incomum => Tempos.pop,
    Raridade.raro => Tempos.ouroVoa,
    Raridade.epico => Tempos.numeroSobe,
    Raridade.lendario => Tempos.lendario,
  };
}

/// Cerimônia de revelação de um item conforme sua [raridade].
class RevelacaoItem extends ConsumerStatefulWidget {
  /// Envolve [filho] com efeito visual de revelação da [raridade].
  const RevelacaoItem({
    super.key,
    required this.raridade,
    required this.filho,
    this.aoConcluir,
    this.reduzirMovimento,
  });

  /// Raridade que dita o efeito, cores, rótulo e duração da revelação.
  final Raridade raridade;

  /// Conteúdo revelado (normalmente um `ItemCard`).
  final Widget filho;

  /// Chamado uma única vez ao final da cerimônia de revelação.
  final VoidCallback? aoConcluir;

  /// Sobrescreve a preferência global de reduzir movimento quando informado.
  final bool? reduzirMovimento;

  @override
  ConsumerState<RevelacaoItem> createState() => _RevelacaoItemState();
}

class _RevelacaoItemState extends ConsumerState<RevelacaoItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cerimoniaController;
  late Animation<double> _escalaPop;
  bool _concluiu = false;

  @override
  void initState() {
    super.initState();
    _cerimoniaController = AnimationController(
      vsync: this,
      duration: duracaoRevelacao(widget.raridade),
    )..addStatusListener(_aoMudarStatus);
    _configurarPop();
    _tocarSomRevelacao();
    _cerimoniaController.forward();
  }

  void _tocarSomRevelacao() {
    final efeito = widget.raridade == Raridade.lendario
        ? EfeitoSonoro.lendario
        : EfeitoSonoro.bau;
    unawaited(ref.read(sonsProvider).tocar(efeito));
  }

  void _configurarPop() {
    final duracaoMs = duracaoRevelacao(widget.raridade).inMilliseconds;
    final fracaoPop = (Tempos.pop.inMilliseconds / duracaoMs).clamp(0.15, 1.0);
    _escalaPop = CurvedAnimation(
      parent: _cerimoniaController,
      curve: Interval(0.0, fracaoPop, curve: Curves.easeOutBack),
    );
  }

  void _aoMudarStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_concluiu) {
      _concluiu = true;
      widget.aoConcluir?.call();
    }
  }

  @override
  void didUpdateWidget(covariant RevelacaoItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.raridade != widget.raridade) {
      _cerimoniaController.duration = duracaoRevelacao(widget.raridade);
      _configurarPop();
      _concluiu = false;
      _tocarSomRevelacao();
      _cerimoniaController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _cerimoniaController
      ..removeStatusListener(_aoMudarStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cor = corDaRaridade(widget.raridade);
    final desabilitado = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final configReduzir = ref.watch(
      configProvider.select((c) => c.reduzirMovimento),
    );
    final reduzir = widget.reduzirMovimento ?? (desabilitado || configReduzir);

    final Widget cartao = reduzir
        ? widget.filho
        : ScaleTransition(scale: _escalaPop, child: widget.filho);

    final Widget? fundoEfeito = switch (widget.raridade) {
      Raridade.comum => null,
      Raridade.incomum => BrilhosRevelacao(cor: cor.glow, animar: !reduzir),
      Raridade.raro => _AnelLuzRaro(
        cor: cor.glow,
        animacao: _cerimoniaController,
        reduzirMovimento: reduzir,
      ),
      Raridade.epico => Raios(cor: cor.glow, girar: !reduzir),
      Raridade.lendario => Stack(
        alignment: Alignment.center,
        children: [
          Raios(cor: cor.glow, girar: !reduzir),
          BrilhosRevelacao(cor: cor.glow, animar: !reduzir),
        ],
      ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (widget.raridade == Raridade.lendario)
          Fita(cor.rotulo, matiz: cor.matiz)
        else
          TextoContornado(cor.rotulo, contorno: cor.edge, tamanho: 18),
        const SizedBox(height: Espaco.s2),
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [?fundoEfeito, cartao],
        ),
      ],
    );
  }
}

class _AnelLuzRaro extends StatelessWidget {
  const _AnelLuzRaro({
    required this.cor,
    required this.animacao,
    required this.reduzirMovimento,
  });

  final Color cor;
  final Animation<double> animacao;
  final bool reduzirMovimento;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: SizedBox.square(
            dimension: 260,
            child: reduzirMovimento
                ? CustomPaint(
                    painter: _PintorAnelLuz(
                      cor: cor,
                      progresso: 0.65,
                      estatico: true,
                    ),
                  )
                : AnimatedBuilder(
                    animation: animacao,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _PintorAnelLuz(
                          cor: cor,
                          progresso: animacao.value,
                          estatico: false,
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

class _PintorAnelLuz extends CustomPainter {
  const _PintorAnelLuz({
    required this.cor,
    required this.progresso,
    required this.estatico,
  });

  final Color cor;
  final double progresso;
  final bool estatico;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final centro = Offset(size.width / 2, size.height / 2);
    final raioMax = math.min(size.width, size.height) * 0.48;
    final t = progresso.clamp(0.0, 1.0);
    final raioAtual = estatico ? raioMax * 0.78 : raioMax * (0.35 + 0.65 * t);
    final opacidade = estatico ? 0.35 : (1.0 - t * 0.65) * 0.85;

    final haloPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..color = cor.withValues(alpha: opacidade * 0.35);
    canvas.drawCircle(centro, raioAtual, haloPaint);

    final anelPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = cor.withValues(alpha: opacidade);
    canvas.drawCircle(centro, raioAtual, anelPaint);
  }

  @override
  bool shouldRepaint(covariant _PintorAnelLuz oldDelegate) {
    return oldDelegate.cor != cor ||
        oldDelegate.progresso != progresso ||
        oldDelegate.estatico != estatico;
  }
}
