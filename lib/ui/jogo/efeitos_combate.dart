import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/ui/jogo/moedas_voando.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/jogo/numero_dano.dart';
import 'package:masmorra_viva/ui/jogo/tremor.dart';
import 'package:masmorra_viva/ui/kit/pilula_moeda.dart';

/// Controlador imperativo para disparar efeitos visuais de combate em
/// [CamadaEfeitosCombate].
class ControladorEfeitosCombate extends ChangeNotifier {
  final List<_ComandoEfeito> _fila = <_ComandoEfeito>[];

  /// Reproduz a lista de [eventos] do turno em ordem cronológica.
  void reproduzirEventos(List<EventoCombate> eventos) {
    if (eventos.isEmpty) {
      return;
    }
    _fila.add(_ComandoEventos(List<EventoCombate>.unmodifiable(eventos)));
    notifyListeners();
  }

  /// Dispara o voo das moedas de recompensa em direção à [PilulaMoeda].
  void dispararOuro({Offset? origem}) {
    _fila.add(_ComandoOuro(origem: origem));
    notifyListeners();
  }

  List<_ComandoEfeito> _drenarComandos() {
    if (_fila.isEmpty) {
      return const <_ComandoEfeito>[];
    }
    final copia = List<_ComandoEfeito>.unmodifiable(_fila);
    _fila.clear();
    return copia;
  }
}

sealed class _ComandoEfeito {
  const _ComandoEfeito();
}

final class _ComandoEventos extends _ComandoEfeito {
  const _ComandoEventos(this.eventos);

  final List<EventoCombate> eventos;
}

final class _ComandoOuro extends _ComandoEfeito {
  const _ComandoOuro({this.origem});

  final Offset? origem;
}

/// Anel dourado expansivo exibido no impacto de golpes críticos.
class AnelCritico extends StatefulWidget {
  /// Cria o anel dourado de crítico com duração [Tempos.tremidaCritico].
  const AnelCritico({super.key, this.aoConcluir});

  /// Diâmetro total da área de desenho do anel.
  static const double diametro = 220;

  /// Callback disparado ao concluir a expansão do anel.
  final VoidCallback? aoConcluir;

  @override
  State<AnelCritico> createState() => _AnelCriticoState();
}

class _AnelCriticoState extends State<AnelCritico>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: Tempos.tremidaCritico)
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

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(
        child: SizedBox.square(
          dimension: AnelCritico.diametro,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _PintorAnelCritico(progresso: _controller.value),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PintorAnelCritico extends CustomPainter {
  const _PintorAnelCritico({required this.progresso});

  final double progresso;

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeOutCubic.transform(progresso);
    final alpha = (1.0 - progresso).clamp(0.0, 1.0);
    if (alpha <= 0) {
      return;
    }

    final centro = size.center(Offset.zero);
    final raioMin = size.shortestSide * 0.14;
    final raioMax = size.shortestSide * 0.48;
    final raio = raioMin + (raioMax - raioMin) * t;
    final espessura = (10.0 * (1.0 - t * 0.65)).clamp(2.5, 10.0);

    final contorno = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = espessura + 4.0
      ..color = Matizes.gold.edge.withValues(alpha: alpha * 0.75);
    canvas.drawCircle(centro, raio, contorno);

    final principal = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = espessura
      ..color = Matizes.gold.base.withValues(alpha: alpha);
    canvas.drawCircle(centro, raio, principal);

    final brilho = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (espessura * 0.45).clamp(1.5, 4.5)
      ..color = Matizes.gold.top.withValues(alpha: alpha);
    canvas.drawCircle(centro, raio - espessura * 0.2, brilho);
  }

  @override
  bool shouldRepaint(covariant _PintorAnelCritico oldDelegate) =>
      oldDelegate.progresso != progresso;
}

/// Overlay de borda vermelha exibido quando o herói sofre dano.
class BordaDanoHeroi extends StatelessWidget {
  /// Cria o overlay de borda vermelha com espessura fixa.
  const BordaDanoHeroi({super.key});

  static const double _espessuraBorda = 8;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: Matizes.red.base, width: _espessuraBorda),
          ),
        ),
      ),
    );
  }
}

/// Camada que consome eventos de [ControladorEfeitosCombate] e orquestra
/// números de dano, anel crítico, borda de dano no herói, tremida e moedas.
class CamadaEfeitosCombate extends StatefulWidget {
  /// Cria a camada de efeitos envolvendo a arena [child].
  const CamadaEfeitosCombate({
    super.key,
    required this.controlador,
    required this.child,
    this.controladorMonstro,
    this.controladorTremor,
    this.chaveAlvoMoeda,
    this.chaveOrigemMonstro,
    this.origemNumeroDano = const Alignment(0, -0.15),
    this.origemCura = const Alignment(0, 0.42),
    this.onGolpe,
    this.onCritico,
    this.onDanoHeroi,
    this.onMoeda,
    this.reduzirMovimentoOverride,
  });

  /// Controlador que recebe os eventos do turno e o disparo de ouro.
  final ControladorEfeitosCombate controlador;

  /// Conteúdo principal da tela de combate.
  final Widget child;

  /// Controlador opcional do monstro para disparar flash e squash no impacto.
  final ControladorMonstro? controladorMonstro;

  /// Controlador opcional de tremida para golpes, críticos e troca de fase.
  final ControladorTremor? controladorTremor;

  /// Chave global da [PilulaMoeda] para direcionar [MoedasVoando].
  final GlobalKey? chaveAlvoMoeda;

  /// Chave global opcional do monstro para ancorar números, anel e moedas.
  final GlobalKey? chaveOrigemMonstro;

  /// Alinhamento padrão de origem dos números de dano quando sem chave.
  final Alignment origemNumeroDano;

  /// Alinhamento padrão de origem dos números de cura.
  final Alignment origemCura;

  /// Hook opcional chamado a cada golpe normal ou tick de status no monstro.
  final VoidCallback? onGolpe;

  /// Hook opcional chamado em golpes críticos.
  final VoidCallback? onCritico;

  /// Hook opcional chamado quando o herói sofre dano.
  final VoidCallback? onDanoHeroi;

  /// Hook opcional chamado quando as moedas de recompensa são disparadas.
  final VoidCallback? onMoeda;

  /// Sobrescrita opcional de reduzir movimento para testes.
  final bool? reduzirMovimentoOverride;

  @override
  State<CamadaEfeitosCombate> createState() => _CamadaEfeitosCombateState();
}

class _CamadaEfeitosCombateState extends State<CamadaEfeitosCombate> {
  final Set<Timer> _timers = <Timer>{};
  final List<_EntradaNumero> _numeros = <_EntradaNumero>[];
  final List<int> _aneisCriticos = <int>[];
  final List<_EntradaMoedas> _moedas = <_EntradaMoedas>[];

  Timer? _timerBordaDano;
  bool _bordaDanoAtiva = false;
  int _proximoId = 0;

  @override
  void initState() {
    super.initState();
    widget.controlador.addListener(_aoReceberComando);
  }

  @override
  void didUpdateWidget(covariant CamadaEfeitosCombate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controlador != widget.controlador) {
      oldWidget.controlador.removeListener(_aoReceberComando);
      widget.controlador.addListener(_aoReceberComando);
    }
  }

  @override
  void dispose() {
    widget.controlador.removeListener(_aoReceberComando);
    _timerBordaDano?.cancel();
    _timerBordaDano = null;
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
    super.dispose();
  }

  bool get _reduzir =>
      widget.reduzirMovimentoOverride ?? reduzirMovimento(context);

  void _agendarTimer(Duration atraso, VoidCallback acao) {
    late final Timer timer;
    timer = Timer(atraso, () {
      _timers.remove(timer);
      if (!mounted) {
        return;
      }
      acao();
    });
    _timers.add(timer);
  }

  void _aoReceberComando() {
    if (!mounted) {
      return;
    }
    final comandos = widget.controlador._drenarComandos();
    for (final comando in comandos) {
      switch (comando) {
        case _ComandoEventos(:final eventos):
          _executarSequenciaEventos(eventos);
        case _ComandoOuro(:final origem):
          _executarOuro(origem: origem);
      }
    }
  }

  void _executarSequenciaEventos(List<EventoCombate> eventos) {
    final passos = _agruparPassos(eventos);
    if (passos.isEmpty) {
      return;
    }
    final reduzir = _reduzir;
    var atrasoAcumulado = Duration.zero;

    for (var i = 0; i < passos.length; i++) {
      final passo = passos[i];
      if (i > 0 && !reduzir) {
        atrasoAcumulado += Tempos.squash;
      }
      if (atrasoAcumulado == Duration.zero) {
        _dispararPasso(passo, reduzir: reduzir);
      } else {
        final atraso = atrasoAcumulado;
        _agendarTimer(atraso, () => _dispararPasso(passo, reduzir: _reduzir));
      }
    }
  }

  List<_PassoEfeito> _agruparPassos(List<EventoCombate> eventos) {
    final passos = <_PassoEfeito>[];
    for (var i = 0; i < eventos.length; i++) {
      final evento = eventos[i];
      switch (evento.tipo) {
        case TipoEventoCombate.critico:
          int? valorDano;
          var atingiuMonstro = true;
          if (i + 1 < eventos.length &&
              eventos[i + 1].tipo == TipoEventoCombate.danoNoMonstro) {
            valorDano = eventos[i + 1].valor ?? evento.valor;
            i++;
          } else if (i + 1 < eventos.length &&
              eventos[i + 1].tipo == TipoEventoCombate.cura) {
            atingiuMonstro = false;
          } else {
            valorDano = evento.valor;
          }
          passos.add(
            _PassoCritico(valorDano: valorDano, atingiuMonstro: atingiuMonstro),
          );
        case TipoEventoCombate.danoNoMonstro:
          passos.add(_PassoGolpe(valor: evento.valor ?? 0));
        case TipoEventoCombate.statusTick:
          if ((evento.valor ?? 0) > 0) {
            passos.add(_PassoGolpe(valor: evento.valor!));
          }
        case TipoEventoCombate.danoNoHeroi:
          if (evento.valor == null || evento.valor! > 0) {
            passos.add(const _PassoDanoHeroi());
          }
        case TipoEventoCombate.cura:
        case TipoEventoCombate.segundaChance:
          if ((evento.valor ?? 0) > 0) {
            passos.add(_PassoCura(valor: evento.valor!));
          }
        case TipoEventoCombate.defesa:
        case TipoEventoCombate.statusAplicado:
        case TipoEventoCombate.statusExpirou:
        case TipoEventoCombate.atordoadoPulou:
        case TipoEventoCombate.trocaFase:
        case TipoEventoCombate.morteMonstro:
        case TipoEventoCombate.morteHeroi:
        case TipoEventoCombate.fuga:
        case TipoEventoCombate.troca:
        case TipoEventoCombate.intencao:
        case TipoEventoCombate.desmaio:
        case TipoEventoCombate.domado:
        case TipoEventoCombate.domarFalhou:
          break;
      }
    }
    return passos;
  }

  void _dispararPasso(_PassoEfeito passo, {required bool reduzir}) {
    switch (passo) {
      case _PassoGolpe(:final valor):
        widget.controladorMonstro?.golpe();
        widget.controladorTremor?.tremer(
          amplitude: Tremor.amplitudeGolpe,
          duracao: Tempos.squash,
        );
        if (valor > 0) {
          _adicionarNumero(valor: valor, tipo: TipoNumeroDano.dano);
        }
        widget.onGolpe?.call();
      case _PassoCritico(:final valorDano, :final atingiuMonstro):
        if (reduzir) {
          _aplicarImpactoCritico(
            valorDano: valorDano,
            atingiuMonstro: atingiuMonstro,
            reduzir: true,
          );
        } else {
          _agendarTimer(Tempos.pausaCritico, () {
            _aplicarImpactoCritico(
              valorDano: valorDano,
              atingiuMonstro: atingiuMonstro,
              reduzir: _reduzir,
            );
          });
        }
      case _PassoDanoHeroi():
        _ativarBordaDanoHeroi();
        widget.onDanoHeroi?.call();
      case _PassoCura(:final valor):
        _adicionarNumero(valor: valor, tipo: TipoNumeroDano.cura);
    }
  }

  void _aplicarImpactoCritico({
    required int? valorDano,
    required bool atingiuMonstro,
    required bool reduzir,
  }) {
    if (!reduzir) {
      final idAnel = _proximoId++;
      setState(() {
        _aneisCriticos.add(idAnel);
      });
    }
    widget.controladorTremor?.tremer(
      amplitude: Tremor.amplitudeCritico,
      duracao: Tempos.tremidaCritico,
    );
    if (atingiuMonstro) {
      widget.controladorMonstro?.golpe();
    }
    if (valorDano != null && valorDano > 0) {
      _adicionarNumero(valor: valorDano, tipo: TipoNumeroDano.critico);
    }
    widget.onCritico?.call();
  }

  void _ativarBordaDanoHeroi() {
    _timerBordaDano?.cancel();
    setState(() {
      _bordaDanoAtiva = true;
    });
    _timerBordaDano = Timer(Tempos.danoHeroi, () {
      _timerBordaDano = null;
      if (!mounted) {
        return;
      }
      setState(() {
        _bordaDanoAtiva = false;
      });
    });
  }

  void _adicionarNumero({required int valor, required TipoNumeroDano tipo}) {
    final id = _proximoId++;
    final deslocamentoX = ((_numeros.length % 3) - 1) * 18.0;
    setState(() {
      _numeros.add(
        _EntradaNumero(
          id: id,
          valor: valor,
          tipo: tipo,
          deslocamentoX: deslocamentoX,
        ),
      );
    });
  }

  void _executarOuro({Offset? origem}) {
    widget.onMoeda?.call();
    if (_reduzir) {
      return;
    }
    final id = _proximoId++;
    setState(() {
      _moedas.add(_EntradaMoedas(id: id, origemExplicita: origem));
    });
  }

  Offset? _centroLocalDoMonstro() {
    final chave = widget.chaveOrigemMonstro;
    if (chave == null) {
      return null;
    }
    final global = PilulaMoeda.centroDoAlvo(chave);
    final render = context.findRenderObject();
    if (global == null || render is! RenderBox || !render.attached) {
      return null;
    }
    return render.globalToLocal(global);
  }

  Offset _origemParaMonstro(Size tamanhoArea) {
    return _centroLocalDoMonstro() ??
        widget.origemNumeroDano.alongSize(tamanhoArea);
  }

  @override
  Widget build(BuildContext context) {
    final reduzir = _reduzir;

    return LayoutBuilder(
      builder: (context, constraints) {
        final tamanhoArea = constraints.biggest;
        final centroMonstro = _origemParaMonstro(tamanhoArea);
        final centroCura = widget.origemCura.alongSize(tamanhoArea);

        return Stack(
          fit: StackFit.passthrough,
          clipBehavior: Clip.none,
          children: [
            widget.child,
            for (final idAnel in _aneisCriticos)
              Positioned(
                key: ValueKey<String>('anel_$idAnel'),
                left: centroMonstro.dx - AnelCritico.diametro / 2,
                top: centroMonstro.dy - AnelCritico.diametro / 2,
                child: AnelCritico(
                  aoConcluir: () {
                    if (!mounted) {
                      return;
                    }
                    setState(() {
                      _aneisCriticos.remove(idAnel);
                    });
                  },
                ),
              ),
            for (final entrada in _numeros)
              Positioned(
                key: ValueKey<String>('numero_${entrada.id}'),
                left:
                    (entrada.tipo == TipoNumeroDano.cura
                        ? centroCura.dx
                        : centroMonstro.dx) +
                    entrada.deslocamentoX -
                    40,
                top:
                    (entrada.tipo == TipoNumeroDano.cura
                        ? centroCura.dy
                        : centroMonstro.dy) -
                    24,
                width: 80,
                child: Center(
                  child: NumeroDano(
                    valor: entrada.valor,
                    tipo: entrada.tipo,
                    reduzirMovimentoOverride: reduzir,
                    aoConcluir: () {
                      if (!mounted) {
                        return;
                      }
                      setState(() {
                        _numeros.removeWhere((item) => item.id == entrada.id);
                      });
                    },
                  ),
                ),
              ),
            for (final lote in _moedas)
              Positioned.fill(
                key: ValueKey<String>('moedas_${lote.id}'),
                child: MoedasVoando(
                  origem: lote.origemExplicita ?? centroMonstro,
                  chaveAlvo: widget.chaveAlvoMoeda,
                  reduzirMovimentoOverride: reduzir,
                  aoConcluir: () {
                    if (!mounted) {
                      return;
                    }
                    setState(() {
                      _moedas.removeWhere((item) => item.id == lote.id);
                    });
                  },
                ),
              ),
            if (_bordaDanoAtiva) const Positioned.fill(child: BordaDanoHeroi()),
          ],
        );
      },
    );
  }
}

sealed class _PassoEfeito {
  const _PassoEfeito();
}

final class _PassoGolpe extends _PassoEfeito {
  const _PassoGolpe({required this.valor});

  final int valor;
}

final class _PassoCritico extends _PassoEfeito {
  const _PassoCritico({required this.valorDano, required this.atingiuMonstro});

  final int? valorDano;
  final bool atingiuMonstro;
}

final class _PassoDanoHeroi extends _PassoEfeito {
  const _PassoDanoHeroi();
}

final class _PassoCura extends _PassoEfeito {
  const _PassoCura({required this.valor});

  final int valor;
}

class _EntradaNumero {
  const _EntradaNumero({
    required this.id,
    required this.valor,
    required this.tipo,
    required this.deslocamentoX,
  });

  final int id;
  final int valor;
  final TipoNumeroDano tipo;
  final double deslocamentoX;
}

class _EntradaMoedas {
  const _EntradaMoedas({required this.id, this.origemExplicita});

  final int id;
  final Offset? origemExplicita;
}
