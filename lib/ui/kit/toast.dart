import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';

VoidCallback? _fecharToastAtual;
Object? _tokenToastAtual;

/// Exibe um aviso flutuante sobre o [Overlay] disponível em [context].
///
/// Entra com animação de pop (`Tempos.pop` + `Curves.easeOutBack`) e se remove
/// automaticamente após `Tempos.toastVisivel`. Chamadas consecutivas substituem
/// o toast anterior sem acumular timers.
void mostrarToast(
  BuildContext context,
  String texto, {
  Matiz matiz = Matizes.navy,
}) {
  if (!context.mounted) return;
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;

  // Substitui qualquer toast ativo para evitar sobreposição em toques rápidos.
  _fecharToastAtual?.call();
  _fecharToastAtual = null;
  _tokenToastAtual = null;

  final token = Object();
  var removida = false;
  late final OverlayEntry entrada;

  void marcarDescartado() {
    removida = true;
    if (identical(_tokenToastAtual, token)) {
      _fecharToastAtual = null;
      _tokenToastAtual = null;
    }
  }

  void removerEntrada() {
    if (removida) return;
    marcarDescartado();
    if (overlay.mounted) {
      entrada.remove();
    }
  }

  _tokenToastAtual = token;
  _fecharToastAtual = removerEntrada;

  entrada = OverlayEntry(
    builder: (_) => _ConteudoToast(
      texto: texto,
      matiz: matiz,
      onConcluir: removerEntrada,
      onDescartar: marcarDescartado,
    ),
  );

  overlay.insert(entrada);
}

class _ConteudoToast extends StatefulWidget {
  const _ConteudoToast({
    required this.texto,
    required this.matiz,
    required this.onConcluir,
    required this.onDescartar,
  });

  final String texto;
  final Matiz matiz;
  final VoidCallback onConcluir;
  final VoidCallback onDescartar;

  @override
  State<_ConteudoToast> createState() => _ConteudoToastState();
}

class _ConteudoToastState extends State<_ConteudoToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controlador;
  late final CurvedAnimation _escala;
  Timer? _temporizador;

  @override
  void initState() {
    super.initState();
    _controlador = AnimationController(vsync: this, duration: Tempos.pop);
    _escala = CurvedAnimation(parent: _controlador, curve: Curves.easeOutBack);
    _controlador.forward();
    _temporizador = Timer(Tempos.toastVisivel, _aoExpirar);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduzirMovimento(context)) {
      _controlador.value = 1.0;
    }
  }

  void _aoExpirar() {
    if (!mounted) return;
    widget.onConcluir();
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    _temporizador = null;
    _escala.dispose();
    _controlador.dispose();
    widget.onDescartar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final raio = BorderRadius.circular(Raios.lg);
    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Espaco.s4,
              Espaco.s4,
              Espaco.s4,
              Espaco.s8,
            ),
            child: ScaleTransition(
              scale: _escala,
              child: Semantics(
                liveRegion: true,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 360),
                  decoration: BoxDecoration(
                    borderRadius: raio,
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
                    border: Border.all(
                      color: widget.matiz.edge,
                      width: Contornos.md,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: CoresJogo.sombraDifusa,
                        blurRadius: 14,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: Espaco.s4,
                    vertical: Espaco.s3,
                  ),
                  child: TextoContornado(
                    widget.texto,
                    contorno: widget.matiz.edge,
                    tamanho: 15,
                    alinhamento: TextAlign.center,
                    maxLinhas: 2,
                    overflow: TextOverflow.ellipsis,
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
