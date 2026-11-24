import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/tema.dart';
import '../../app/tempos.dart';
import '../../servicos/sons.dart';

/// Botão e superfície tátil no estilo Stud UI com gradiente, brilho e lip rígido.
class Chunk extends StatefulWidget {
  const Chunk({
    super.key,
    required this.matiz,
    this.raio = Raios.md,
    this.lip = Lip.md,
    required this.child,
    this.onTap,
    this.habilitado = true,
    this.semantica,
    this.padding,
  });

  /// Gancho global opcional para som e resposta tátil ao acionar um botão.
  static VoidCallback? onPressFeedback;

  final Matiz matiz;
  final double raio;
  final double lip;
  final Widget child;
  final VoidCallback? onTap;
  final bool habilitado;
  final String? semantica;
  final EdgeInsetsGeometry? padding;

  @override
  State<Chunk> createState() => _ChunkState();
}

class _ChunkState extends State<Chunk> {
  bool _pressionado = false;
  Offset? _inicioToque;

  bool get _interativo => widget.habilitado && widget.onTap != null;

  @override
  void didUpdateWidget(Chunk oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_interativo && (_pressionado || _inicioToque != null)) {
      _pressionado = false;
      _inicioToque = null;
    }
  }

  void _aoIniciarToque(PointerDownEvent evento) {
    if (!_interativo) return;
    if (evento.kind == PointerDeviceKind.mouse &&
        evento.buttons != kPrimaryButton) {
      return;
    }
    setState(() {
      _pressionado = true;
      _inicioToque = evento.position;
    });
  }

  void _aoMoverToque(PointerMoveEvent evento) {
    final inicio = _inicioToque;
    if (inicio == null) return;
    // Cancela o afundamento visual se o toque virar arraste em rolagem.
    if ((evento.position - inicio).distance > kTouchSlop) {
      setState(() {
        _pressionado = false;
        _inicioToque = null;
      });
    }
  }

  void _aoEncerrarToque([PointerEvent? _]) {
    if (!_pressionado && _inicioToque == null) return;
    setState(() {
      _pressionado = false;
      _inicioToque = null;
    });
  }

  void _aoTocar() {
    if (!_interativo) return;
    final feedback = Chunk.onPressFeedback;
    if (feedback != null) {
      feedback();
    } else {
      try {
        unawaited(
          ProviderScope.containerOf(
            context,
            listen: false,
          ).read(sonsProvider).tocar(EfeitoSonoro.clique),
        );
      } on Object {
        // Ignora quando não há ProviderScope acima (ex.: testes isolados/golden).
      }
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final matizEfetivo = widget.habilitado
        ? widget.matiz
        : Matizes.desabilitado;
    final lipEfetivo = math.max(0.0, widget.lip);
    final pressionadoEfetivo = _interativo && _pressionado;
    final raioInterno = math.max(0.0, widget.raio - Contornos.md);

    return Semantics(
      container: true,
      button: true,
      enabled: widget.habilitado,
      label: widget.semantica,
      onTap: _interativo ? _aoTocar : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: Espaco.toqueMin,
          minHeight: Espaco.toqueMin,
        ),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _interativo ? _aoIniciarToque : null,
          onPointerMove: _interativo ? _aoMoverToque : null,
          onPointerUp: _interativo ? _aoEncerrarToque : null,
          onPointerCancel: _interativo ? _aoEncerrarToque : null,
          child: GestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
            onTap: _interativo ? _aoTocar : null,
            child: Padding(
              // Reserva o espaço inferior do lip para não cortar a sombra nem o afundamento.
              padding: EdgeInsets.only(bottom: lipEfetivo),
              child: AnimatedContainer(
                duration: Tempos.toque,
                transform: Matrix4.translationValues(
                  0,
                  pressionadoEfetivo ? lipEfetivo : 0,
                  0,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      matizEfetivo.top,
                      matizEfetivo.base,
                      matizEfetivo.bottom,
                    ],
                    stops: const [0.0, 0.5, 1.0],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  border: Border.all(
                    color: matizEfetivo.edge,
                    width: Contornos.md,
                  ),
                  borderRadius: BorderRadius.circular(widget.raio),
                  boxShadow: [
                    BoxShadow(
                      color: matizEfetivo.edge,
                      offset: Offset(0, pressionadoEfetivo ? 0 : lipEfetivo),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(raioInterno),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: Espaco.s2,
                        child: IgnorePointer(
                          child: ColoredBox(color: CoresJogo.brilhoTopo),
                        ),
                      ),
                      const Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        height: Espaco.s1,
                        child: IgnorePointer(
                          child: ColoredBox(color: CoresJogo.sombraBase),
                        ),
                      ),
                      Padding(
                        padding:
                            widget.padding ??
                            const EdgeInsets.symmetric(
                              horizontal: Espaco.s4,
                              vertical: Espaco.s3,
                            ),
                        child: ExcludeSemantics(
                          excluding: widget.semantica != null,
                          child: widget.child,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
