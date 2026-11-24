import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';

/// Estado visual e interativo de uma sala na grade do mapa.
enum EstadoNoSala { feita, atual, alcancavel, bloqueada }

/// Nó circular representando uma sala do mapa com matiz, ícone e estado.
class NoSala extends StatefulWidget {
  /// Cria o nó da [sala] no [estado] especificado.
  const NoSala({
    super.key,
    required this.sala,
    required this.estado,
    this.onTap,
    this.reduzirMovimento = false,
  });

  /// Diâmetro padrão dos nós de sala comuns.
  static const double diametro = 76.0;

  /// Diâmetro ampliado para o nó da sala do chefe.
  static const double diametroChefe = 96.0;

  /// Tamanho do ícone para nós de sala comuns.
  static const double tamanhoIcone = 34.0;

  /// Tamanho do ícone para o nó da sala do chefe.
  static const double tamanhoIconeChefe = 44.0;

  /// Dados da sala representada por este nó.
  final Sala sala;

  /// Estado visual atual da sala para o jogador.
  final EstadoNoSala estado;

  /// Callback disparado ao tocar quando [estado] é [EstadoNoSala.alcancavel].
  final VoidCallback? onTap;

  /// Desativa o pulso contínuo quando verdadeiro.
  final bool reduzirMovimento;

  @override
  State<NoSala> createState() => _NoSalaState();
}

class _NoSalaState extends State<NoSala> with SingleTickerProviderStateMixin {
  late final AnimationController _pulsoController;
  late final Animation<double> _escala;
  bool _animacoesDesabilitadas = false;

  @override
  void initState() {
    super.initState();
    _pulsoController = AnimationController(
      vsync: this,
      duration: Tempos.respiracao,
    );
    _escala = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulsoController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animacoesDesabilitadas = reduzirMovimento(context);
    _sincronizarPulso();
  }

  @override
  void didUpdateWidget(covariant NoSala oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.estado != widget.estado ||
        oldWidget.reduzirMovimento != widget.reduzirMovimento) {
      _sincronizarPulso();
    }
  }

  void _sincronizarPulso() {
    final devePulsar =
        widget.estado == EstadoNoSala.alcancavel &&
        !widget.reduzirMovimento &&
        !_animacoesDesabilitadas;
    if (devePulsar) {
      if (!_pulsoController.isAnimating) {
        _pulsoController.repeat(reverse: true);
      }
    } else {
      _pulsoController.stop();
      _pulsoController.value = 0.0;
    }
  }

  @override
  void dispose() {
    _pulsoController.dispose();
    super.dispose();
  }

  (Matiz, NomeIcone, String) _aparenciaSala() {
    return switch (widget.sala.tipo) {
      TipoSala.combate => (Matizes.red, NomeIcone.combate, 'Combate'),
      TipoSala.elite => (Matizes.gold, NomeIcone.espada, 'Elite'),
      TipoSala.evento => (Matizes.purple, NomeIcone.evento, 'Evento'),
      TipoSala.bau => (Matizes.orange, NomeIcone.bau, 'Baú'),
      TipoSala.fogueira => (Matizes.green, NomeIcone.fogueira, 'Fogueira'),
      TipoSala.chefe => (Matizes.red, NomeIcone.chefe, 'Chefe'),
    };
  }

  String _rotuloEstado() {
    return switch (widget.estado) {
      EstadoNoSala.feita => 'concluída',
      EstadoNoSala.atual => 'sala atual',
      EstadoNoSala.alcancavel => 'alcançável',
      EstadoNoSala.bloqueada => 'bloqueada',
    };
  }

  @override
  Widget build(BuildContext context) {
    final (matizBase, icone, rotuloTipo) = _aparenciaSala();
    final alcancavel = widget.estado == EstadoNoSala.alcancavel;
    final interativo = alcancavel && widget.onTap != null;
    final matiz = widget.estado == EstadoNoSala.feita
        ? Matizes.desabilitado
        : matizBase;
    final ehChefe = widget.sala.tipo == TipoSala.chefe;
    final diametro = ehChefe ? NoSala.diametroChefe : NoSala.diametro;
    final tamanhoIcone = ehChefe
        ? NoSala.tamanhoIconeChefe
        : NoSala.tamanhoIcone;

    final double opacidade = switch (widget.estado) {
      EstadoNoSala.feita => 0.45,
      EstadoNoSala.bloqueada => 0.38,
      EstadoNoSala.atual || EstadoNoSala.alcancavel => 1.0,
    };

    Widget circulo = Container(
      width: diametro,
      height: diametro,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [matiz.top, matiz.base, matiz.bottom],
          stops: const [0.0, 0.5, 1.0],
        ),
        border: Border.all(color: matiz.edge, width: Contornos.md),
        boxShadow: [
          BoxShadow(color: matiz.edge, offset: const Offset(0, Lip.sm)),
        ],
      ),
      alignment: Alignment.center,
      child: Icone(icone, tamanho: tamanhoIcone),
    );

    if (widget.estado == EstadoNoSala.atual) {
      circulo = Container(
        padding: const EdgeInsets.all(Espaco.s1),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: CoresJogo.branco, width: Contornos.lg),
        ),
        child: circulo,
      );
    }

    if (opacidade < 1.0) {
      circulo = Opacity(opacity: opacidade, child: circulo);
    }

    if (alcancavel) {
      circulo = AnimatedBuilder(
        animation: _escala,
        builder: (context, child) {
          return Transform.scale(scale: _escala.value, child: child);
        },
        child: circulo,
      );
    }

    return Semantics(
      container: true,
      button: alcancavel,
      enabled: alcancavel,
      excludeSemantics: true,
      label: '$rotuloTipo, andar ${widget.sala.andar}, ${_rotuloEstado()}',
      onTap: interativo ? widget.onTap : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: interativo ? widget.onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: Espaco.toqueMin,
            minHeight: Espaco.toqueMin,
          ),
          child: Center(child: circulo),
        ),
      ),
    );
  }
}
