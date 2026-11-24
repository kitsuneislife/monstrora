import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';

/// Exibe texto progressivamente em ritmo de máquina de escrever; toque pula para o fim.
class TextoMaquina extends StatefulWidget {
  /// Cria uma animação de máquina de escrever para [texto].
  const TextoMaquina(
    this.texto, {
    super.key,
    this.estilo,
    this.alinhamento,
    this.intervaloPorLetra = Tempos.letra,
    this.aoConcluir,
  });

  /// Conteúdo completo a ser revelado.
  final String texto;

  /// Estilo tipográfico opcional aplicado ao texto.
  final TextStyle? estilo;

  /// Alinhamento horizontal opcional.
  final TextAlign? alinhamento;

  /// Intervalo entre cada grafema revelado (padrão: `Tempos.letra`, 25 ms).
  final Duration intervaloPorLetra;

  /// Callback disparado uma única vez quando todo o texto é exibido.
  final VoidCallback? aoConcluir;

  @override
  State<TextoMaquina> createState() => _TextoMaquinaState();
}

class _TextoMaquinaState extends State<TextoMaquina> {
  static const double _escalaMaxima = 1.3;

  late List<String> _grafemas;
  Timer? _timer;
  int _visiveis = 0;
  bool _reduzirMovimento = false;
  bool _notificouConclusao = false;
  bool _inicializado = false;

  @override
  void initState() {
    super.initState();
    _grafemas = widget.texto.characters.toList(growable: false);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduzir = reduzirMovimento(context);
    if (!_inicializado) {
      _inicializado = true;
      _reduzirMovimento = reduzir;
      _iniciarExibicao();
      return;
    }
    if (reduzir != _reduzirMovimento) {
      _reduzirMovimento = reduzir;
      if (_reduzirMovimento && _visiveis < _grafemas.length) {
        _timer?.cancel();
        _visiveis = _grafemas.length;
        _notificarConclusao();
      }
    }
  }

  @override
  void didUpdateWidget(covariant TextoMaquina oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.texto != widget.texto ||
        oldWidget.intervaloPorLetra != widget.intervaloPorLetra) {
      _grafemas = widget.texto.characters.toList(growable: false);
      _notificouConclusao = false;
      _iniciarExibicao();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _iniciarExibicao() {
    _timer?.cancel();
    if (_reduzirMovimento ||
        _grafemas.isEmpty ||
        widget.intervaloPorLetra <= Duration.zero) {
      _visiveis = _grafemas.length;
      _notificarConclusao();
      return;
    }

    _visiveis = 0;
    _timer = Timer.periodic(widget.intervaloPorLetra, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_visiveis >= _grafemas.length) {
        timer.cancel();
        _notificarConclusao();
        return;
      }
      setState(() {
        _visiveis++;
      });
      if (_visiveis >= _grafemas.length) {
        timer.cancel();
        _notificarConclusao();
      }
    });
  }

  void _pularParaFim() {
    if (_visiveis >= _grafemas.length) {
      _notificarConclusao();
      return;
    }
    _timer?.cancel();
    setState(() {
      _visiveis = _grafemas.length;
    });
    _notificarConclusao();
  }

  void _notificarConclusao() {
    if (_notificouConclusao) {
      return;
    }
    _notificouConclusao = true;
    widget.aoConcluir?.call();
  }

  @override
  Widget build(BuildContext context) {
    final textoParcial = _visiveis >= _grafemas.length
        ? widget.texto
        : _grafemas.take(_visiveis).join();
    final escala = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: _escalaMaxima);
    final estiloEfetivo =
        widget.estilo ??
        const TextStyle(
          fontFamily: Fontes.texto,
          fontSize: 15,
          height: 1.35,
          color: CoresJogo.tinta,
        );
    final completo = _visiveis >= _grafemas.length;

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: widget.texto,
      onTap: completo ? null : _pularParaFim,
      child: GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: _pularParaFim,
        child: Text(
          textoParcial,
          style: estiloEfetivo,
          textAlign: widget.alinhamento,
          textScaler: escala,
        ),
      ),
    );
  }
}
