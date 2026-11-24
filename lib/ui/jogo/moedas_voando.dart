import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/pilula_moeda.dart';

/// Overlay que anima pequenas moedas de [origem] até [PilulaMoeda.centroDoAlvo]
/// ao longo de [Tempos.ouroVoa].
///
/// Quando [reduzirMovimento] está ativo, não renderiza moedas e conclui de forma
/// limpa sem animar.
class MoedasVoando extends StatefulWidget {
  /// Cria uma animação de moedas voando até o alvo da pílula de ouro.
  const MoedasVoando({
    super.key,
    required this.origem,
    this.chaveAlvo,
    this.destinoFallback,
    this.quantidade = quantidadePadrao,
    this.aoConcluir,
    this.reduzirMovimentoOverride,
  });

  /// Quantidade padrão de moedas lançadas na vitória.
  static const int quantidadePadrao = 5;

  /// Tamanho de cada ícone de moeda em pixels lógicos.
  static const double tamanhoMoeda = 20;

  /// Posição inicial local dentro da camada de overlay.
  final Offset origem;

  /// Chave global anexada à [PilulaMoeda] de destino.
  final GlobalKey? chaveAlvo;

  /// Destino local usado caso [chaveAlvo] ainda não tenha tamanho válido.
  final Offset? destinoFallback;

  /// Quantidade de moedas exibidas simultaneamente.
  final int quantidade;

  /// Callback disparado quando todas as moedas chegam ao destino.
  final VoidCallback? aoConcluir;

  /// Sobrescrita opcional para testes ou contextos sem `ProviderScope`.
  final bool? reduzirMovimentoOverride;

  @override
  State<MoedasVoando> createState() => _MoedasVoandoState();
}

class _MoedasVoandoState extends State<MoedasVoando>
    with SingleTickerProviderStateMixin {
  static const double _atrasoPorMoeda = 0.06;
  static const double _aberturaArcoX = 22;
  static const double _alturaArcoY = 48;

  late final AnimationController _controller;
  bool _iniciado = false;
  bool _concluido = false;
  bool _reduzir = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: Tempos.ouroVoa)
      ..addStatusListener(_aoMudarStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduzir = widget.reduzirMovimentoOverride ?? reduzirMovimento(context);
    if (_iniciado) {
      return;
    }
    _iniciado = true;
    if (_reduzir) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _notificarConclusao();
      });
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller
      ..removeStatusListener(_aoMudarStatus)
      ..dispose();
    super.dispose();
  }

  void _aoMudarStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _notificarConclusao();
    }
  }

  void _notificarConclusao() {
    if (_concluido || !mounted) {
      return;
    }
    _concluido = true;
    widget.aoConcluir?.call();
  }

  Offset _resolverDestinoLocal(Size tamanhoArea) {
    final chave = widget.chaveAlvo;
    if (chave != null) {
      final global = PilulaMoeda.centroDoAlvo(chave);
      final render = context.findRenderObject();
      if (global != null && render is RenderBox && render.attached) {
        return render.globalToLocal(global);
      }
    }
    return widget.destinoFallback ?? Offset(tamanhoArea.width - 48, 28);
  }

  Offset _bezierQuadratica(Offset p0, Offset p1, Offset p2, double t) {
    final u = 1.0 - t;
    return Offset(
      u * u * p0.dx + 2 * u * t * p1.dx + t * t * p2.dx,
      u * u * p0.dy + 2 * u * t * p1.dy + t * t * p2.dy,
    );
  }

  @override
  Widget build(BuildContext context) {
    _reduzir = widget.reduzirMovimentoOverride ?? reduzirMovimento(context);
    if (_reduzir) {
      return const SizedBox.shrink();
    }

    const metade = MoedasVoando.tamanhoMoeda / 2;
    final quantidade = widget.quantidade;

    return RepaintBoundary(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final tamanhoArea = constraints.biggest;
            return AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final destino = _resolverDestinoLocal(tamanhoArea);
                final progressoGeral = _controller.value;
                final duracaoIndividual =
                    1.0 - _atrasoPorMoeda * (quantidade - 1).clamp(0, 10);

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (var i = 0; i < quantidade; i++)
                      _construirMoeda(
                        indice: i,
                        total: quantidade,
                        progressoGeral: progressoGeral,
                        duracaoIndividual: duracaoIndividual,
                        destino: destino,
                        metade: metade,
                        icone: child!,
                      ),
                  ],
                );
              },
              child: const Icone(
                NomeIcone.ouro,
                tamanho: MoedasVoando.tamanhoMoeda,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _construirMoeda({
    required int indice,
    required int total,
    required double progressoGeral,
    required double duracaoIndividual,
    required Offset destino,
    required double metade,
    required Widget icone,
  }) {
    final inicio = indice * _atrasoPorMoeda;
    final tBruto = ((progressoGeral - inicio) / duracaoIndividual).clamp(
      0.0,
      1.0,
    );
    final t = Curves.easeInOutCubic.transform(tBruto);
    final deslocamentoIndice = indice - (total - 1) / 2;
    final pontoControle = Offset(
      (widget.origem.dx + destino.dx) / 2 + deslocamentoIndice * _aberturaArcoX,
      (widget.origem.dy < destino.dy ? widget.origem.dy : destino.dy) -
          _alturaArcoY,
    );
    final posicao = _bezierQuadratica(widget.origem, pontoControle, destino, t);
    final opacidade = tBruto <= 0.0
        ? 0.0
        : (tBruto > 0.85 ? ((1.0 - tBruto) / 0.15).clamp(0.0, 1.0) : 1.0);
    final escala = tBruto > 0.85 ? (1.0 - (tBruto - 0.85) * 2.0) : 1.0;

    return Positioned(
      left: posicao.dx - metade,
      top: posicao.dy - metade,
      child: Opacity(
        opacity: opacidade,
        child: Transform.scale(scale: escala.clamp(0.6, 1.0), child: icone),
      ),
    );
  }
}
