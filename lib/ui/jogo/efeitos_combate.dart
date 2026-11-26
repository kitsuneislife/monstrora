import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/ui/jogo/efeito_arena.dart';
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
  ///
  /// [elementoHeroi] and [elementoMonstro] pick the impact burst of each
  /// side's hits. [investidaHeroi] makes the player's creature lunge before
  /// its first hit on the monster (a basic attack).
  void reproduzirEventos(
    List<EventoCombate> eventos, {
    Elemento elementoHeroi = Elemento.nenhum,
    Elemento elementoMonstro = Elemento.nenhum,
    bool investidaHeroi = false,
  }) {
    if (eventos.isEmpty) {
      return;
    }
    _fila.add(
      _ComandoEventos(
        List<EventoCombate>.unmodifiable(eventos),
        elementoHeroi: elementoHeroi,
        elementoMonstro: elementoMonstro,
        investidaHeroi: investidaHeroi,
      ),
    );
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
  const _ComandoEventos(
    this.eventos, {
    required this.elementoHeroi,
    required this.elementoMonstro,
    required this.investidaHeroi,
  });

  final List<EventoCombate> eventos;
  final Elemento elementoHeroi;
  final Elemento elementoMonstro;
  final bool investidaHeroi;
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

/// Side of the arena an effect lands on.
enum LadoArena {
  /// The enemy monster (top right).
  monstro,

  /// The player's active creature (bottom left).
  criatura,
}

/// Camada que consome eventos de [ControladorEfeitosCombate] e orquestra
/// números de dano, anel crítico, borda de dano no herói, tremida e moedas,
/// plus lunges, element bursts and faint/tame exits on both fighters.
class CamadaEfeitosCombate extends StatefulWidget {
  /// Cria a camada de efeitos envolvendo a arena [child].
  const CamadaEfeitosCombate({
    super.key,
    required this.controlador,
    required this.child,
    this.controladorMonstro,
    this.controladorCriatura,
    this.controladorTremor,
    this.chaveAlvoMoeda,
    this.chaveOrigemMonstro,
    this.chaveOrigemCriatura,
    this.origemNumeroDano = const Alignment(0, -0.15),
    this.origemCura = const Alignment(0, 0.42),
    this.intervaloPassos = Tempos.squash,
    this.investidas = false,
    this.onGolpe,
    this.onCritico,
    this.onDanoHeroi,
    this.onMoeda,
    this.onImpacto,
    this.onDesfecho,
    this.reduzirMovimentoOverride,
  });

  /// Controlador que recebe os eventos do turno e o disparo de ouro.
  final ControladorEfeitosCombate controlador;

  /// Conteúdo principal da tela de combate.
  final Widget child;

  /// Controlador opcional do monstro para disparar flash e squash no impacto.
  final ControladorMonstro? controladorMonstro;

  /// Optional controller of the player's active creature.
  final ControladorMonstro? controladorCriatura;

  /// Controlador opcional de tremida para golpes, críticos e troca de fase.
  final ControladorTremor? controladorTremor;

  /// Chave global da [PilulaMoeda] para direcionar [MoedasVoando].
  final GlobalKey? chaveAlvoMoeda;

  /// Chave global opcional do monstro para ancorar números, anel e moedas.
  final GlobalKey? chaveOrigemMonstro;

  /// Optional global key of the player's creature, to anchor its effects.
  final GlobalKey? chaveOrigemCriatura;

  /// Alinhamento padrão de origem dos números de dano quando sem chave.
  final Alignment origemNumeroDano;

  /// Alinhamento padrão de origem dos números de cura (and of the
  /// creature's effects when [chaveOrigemCriatura] is missing).
  final Alignment origemCura;

  /// Gap between consecutive steps of a turn.
  final Duration intervaloPassos;

  /// Plays attacker lunges; each lunged hit lands [Tempos.impactoInvestida]
  /// after its step starts.
  final bool investidas;

  /// Hook opcional chamado a cada golpe normal ou tick de status no monstro.
  final VoidCallback? onGolpe;

  /// Hook opcional chamado em golpes críticos.
  final VoidCallback? onCritico;

  /// Hook opcional chamado quando o herói sofre dano.
  final VoidCallback? onDanoHeroi;

  /// Hook opcional chamado quando as moedas de recompensa são disparadas.
  final VoidCallback? onMoeda;

  /// Called when a hit, heal or guard visibly lands on a side, so the screen
  /// can release the HP it held back until then.
  final ValueChanged<LadoArena>? onImpacto;

  /// Called when a faint, defeat or tame exit finishes playing.
  final VoidCallback? onDesfecho;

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
  final List<_EntradaExplosao> _explosoes = <_EntradaExplosao>[];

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

  // Runs [acao] now when [atraso] is zero, else after it.
  void _emOuAgora(Duration atraso, VoidCallback acao) {
    if (atraso == Duration.zero) {
      acao();
    } else {
      _agendarTimer(atraso, acao);
    }
  }

  void _aoReceberComando() {
    if (!mounted) {
      return;
    }
    final comandos = widget.controlador._drenarComandos();
    for (final comando in comandos) {
      switch (comando) {
        case _ComandoEventos():
          _executarSequenciaEventos(comando);
        case _ComandoOuro(:final origem):
          _executarOuro(origem: origem);
      }
    }
  }

  void _executarSequenciaEventos(_ComandoEventos comando) {
    final passos = _agruparPassos(comando);
    if (passos.isEmpty) {
      return;
    }
    final reduzir = _reduzir;
    final investidas = widget.investidas && !reduzir;
    var atrasoAcumulado = Duration.zero;

    for (var i = 0; i < passos.length; i++) {
      final passo = passos[i];
      if (i > 0 && !reduzir) {
        atrasoAcumulado += widget.intervaloPassos;
      }
      final atacante = investidas ? passo.atacante : null;
      if (atacante != null) {
        _emOuAgora(atrasoAcumulado, () => _controladorDe(atacante)?.investir());
        atrasoAcumulado += Tempos.impactoInvestida;
      }
      final atraso = atrasoAcumulado;
      _emOuAgora(atraso, () => _dispararPasso(passo, reduzir: _reduzir));
    }
  }

  ControladorMonstro? _controladorDe(LadoArena lado) => switch (lado) {
    LadoArena.monstro => widget.controladorMonstro,
    LadoArena.criatura => widget.controladorCriatura,
  };

  List<_PassoEfeito> _agruparPassos(_ComandoEventos comando) {
    final eventos = comando.eventos;
    final passos = <_PassoEfeito>[];
    var investidaPendente = comando.investidaHeroi;
    var criaturaCaiu = false;
    var monstroAgiu = false;
    final burstHeroi = efeitoDoElemento(comando.elementoHeroi);
    final burstMonstro = efeitoDoElemento(comando.elementoMonstro);

    // The creature lunges only for its own first hit; once the monster acts,
    // any later hit on it (spikes, reflection) is not a lunge.
    LadoArena? consumirInvestida() {
      if (!investidaPendente) return null;
      investidaPendente = false;
      return LadoArena.criatura;
    }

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
            _PassoCritico(
              valorDano: valorDano,
              atingiuMonstro: atingiuMonstro,
              burst: monstroAgiu ? TipoEfeitoArena.neutro : burstHeroi,
              atacante: atingiuMonstro ? consumirInvestida() : null,
            ),
          );
        case TipoEventoCombate.danoNoMonstro:
          passos.add(
            _PassoGolpe(
              valor: evento.valor ?? 0,
              burst: monstroAgiu ? TipoEfeitoArena.neutro : burstHeroi,
              atacante: consumirInvestida(),
            ),
          );
        case TipoEventoCombate.statusTick:
          if ((evento.valor ?? 0) > 0) {
            passos.add(
              _PassoGolpe(
                valor: evento.valor!,
                burst: efeitoDoStatus(evento.status),
              ),
            );
          }
        case TipoEventoCombate.danoNoHeroi:
          if (evento.doMonstro) {
            investidaPendente = false;
            monstroAgiu = true;
          }
          if (evento.valor == null || evento.valor! > 0) {
            passos.add(
              _PassoDanoHeroi(
                valor: evento.valor ?? 0,
                burst: evento.doMonstro ? burstMonstro : TipoEfeitoArena.neutro,
                atacante: evento.doMonstro ? LadoArena.monstro : null,
              ),
            );
          }
        case TipoEventoCombate.cura:
        case TipoEventoCombate.segundaChance:
          if ((evento.valor ?? 0) > 0) {
            passos.add(
              _PassoCura(
                valor: evento.valor!,
                lado: evento.doMonstro ? LadoArena.monstro : LadoArena.criatura,
              ),
            );
          }
        case TipoEventoCombate.defesa:
          monstroAgiu = monstroAgiu || evento.doMonstro;
          passos.add(
            _PassoEscudo(
              lado: evento.doMonstro ? LadoArena.monstro : LadoArena.criatura,
            ),
          );
        case TipoEventoCombate.morteMonstro:
          passos.add(const _PassoDesfecho(TipoDesfecho.derrotaMonstro));
        case TipoEventoCombate.domado:
          passos.add(const _PassoDesfecho(TipoDesfecho.domado));
        case TipoEventoCombate.domarFalhou:
          passos.add(const _PassoDesfecho(TipoDesfecho.resistiu));
        case TipoEventoCombate.desmaio:
          criaturaCaiu = true;
          passos.add(const _PassoDesfecho(TipoDesfecho.desmaio));
        case TipoEventoCombate.morteHeroi:
          if (!criaturaCaiu) {
            criaturaCaiu = true;
            passos.add(const _PassoDesfecho(TipoDesfecho.desmaio));
          }
        case TipoEventoCombate.statusAplicado:
        case TipoEventoCombate.statusExpirou:
        case TipoEventoCombate.atordoadoPulou:
        case TipoEventoCombate.trocaFase:
        case TipoEventoCombate.fuga:
        case TipoEventoCombate.troca:
        case TipoEventoCombate.intencao:
          break;
      }
    }
    return passos;
  }

  void _dispararPasso(_PassoEfeito passo, {required bool reduzir}) {
    switch (passo) {
      case _PassoGolpe(:final valor, :final burst):
        widget.controladorMonstro?.golpe();
        widget.controladorTremor?.tremer(
          amplitude: Tremor.amplitudeGolpe,
          duracao: Tempos.squash,
        );
        if (valor > 0) {
          _adicionarNumero(valor: valor, tipo: TipoNumeroDano.dano);
        }
        _adicionarExplosao(burst, LadoArena.monstro, reduzir: reduzir);
        widget.onGolpe?.call();
        widget.onImpacto?.call(LadoArena.monstro);
      case _PassoCritico(:final valorDano, :final atingiuMonstro, :final burst):
        if (reduzir) {
          _aplicarImpactoCritico(
            valorDano: valorDano,
            atingiuMonstro: atingiuMonstro,
            burst: burst,
            reduzir: true,
          );
        } else {
          _agendarTimer(Tempos.pausaCritico, () {
            _aplicarImpactoCritico(
              valorDano: valorDano,
              atingiuMonstro: atingiuMonstro,
              burst: burst,
              reduzir: _reduzir,
            );
          });
        }
      case _PassoDanoHeroi(:final valor, :final burst):
        _ativarBordaDanoHeroi();
        widget.controladorCriatura?.golpe();
        if (valor > 0 && widget.controladorCriatura != null) {
          _adicionarNumero(
            valor: valor,
            tipo: TipoNumeroDano.dano,
            lado: LadoArena.criatura,
          );
        }
        _adicionarExplosao(burst, LadoArena.criatura, reduzir: reduzir);
        widget.onDanoHeroi?.call();
        widget.onImpacto?.call(LadoArena.criatura);
      case _PassoCura(:final valor, :final lado):
        _adicionarNumero(valor: valor, tipo: TipoNumeroDano.cura, lado: lado);
        _adicionarExplosao(TipoEfeitoArena.cura, lado, reduzir: reduzir);
        widget.onImpacto?.call(lado);
      case _PassoEscudo(:final lado):
        _adicionarExplosao(TipoEfeitoArena.escudo, lado, reduzir: reduzir);
      case _PassoDesfecho(:final tipo):
        _aplicarDesfecho(tipo, reduzir: reduzir);
    }
  }

  void _aplicarDesfecho(TipoDesfecho tipo, {required bool reduzir}) {
    switch (tipo) {
      case TipoDesfecho.derrotaMonstro:
        widget.controladorMonstro?.derrotar();
        _adicionarExplosao(
          TipoEfeitoArena.poeira,
          LadoArena.monstro,
          reduzir: reduzir,
          noChao: true,
        );
      case TipoDesfecho.domado:
        widget.controladorMonstro?.domar();
        _adicionarExplosao(
          TipoEfeitoArena.domar,
          LadoArena.monstro,
          reduzir: reduzir,
        );
      case TipoDesfecho.resistiu:
        widget.controladorMonstro?.sacudir();
        _adicionarExplosao(
          TipoEfeitoArena.fumaca,
          LadoArena.monstro,
          reduzir: reduzir,
        );
        return;
      case TipoDesfecho.desmaio:
        widget.controladorCriatura?.derrotar();
        _adicionarExplosao(
          TipoEfeitoArena.poeira,
          LadoArena.criatura,
          reduzir: reduzir,
          noChao: true,
        );
    }
    final aoConcluir = widget.onDesfecho;
    if (aoConcluir == null) return;
    if (reduzir) {
      aoConcluir();
    } else {
      _agendarTimer(Tempos.desfecho, () => widget.onDesfecho?.call());
    }
  }

  void _aplicarImpactoCritico({
    required int? valorDano,
    required bool atingiuMonstro,
    required TipoEfeitoArena burst,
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
      _adicionarExplosao(
        burst,
        LadoArena.monstro,
        reduzir: reduzir,
        forte: true,
      );
      widget.onImpacto?.call(LadoArena.monstro);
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

  void _adicionarNumero({
    required int valor,
    required TipoNumeroDano tipo,
    LadoArena? lado,
  }) {
    final id = _proximoId++;
    final deslocamentoX = ((_numeros.length % 3) - 1) * 18.0;
    setState(() {
      _numeros.add(
        _EntradaNumero(
          id: id,
          valor: valor,
          tipo: tipo,
          deslocamentoX: deslocamentoX,
          lado: lado,
        ),
      );
    });
  }

  void _adicionarExplosao(
    TipoEfeitoArena tipo,
    LadoArena lado, {
    required bool reduzir,
    bool forte = false,
    bool noChao = false,
  }) {
    if (reduzir) {
      return;
    }
    // A side with no controller has no fighter drawn; skip its burst.
    if (_controladorDe(lado) == null) {
      return;
    }
    final id = _proximoId++;
    setState(() {
      _explosoes.add(
        _EntradaExplosao(
          id: id,
          tipo: tipo,
          lado: lado,
          forte: forte,
          noChao: noChao,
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

  Rect? _areaLocal(GlobalKey? chave) {
    if (chave == null) {
      return null;
    }
    final alvo = chave.currentContext?.findRenderObject();
    final render = context.findRenderObject();
    if (alvo is! RenderBox ||
        !alvo.attached ||
        !alvo.hasSize ||
        render is! RenderBox ||
        !render.attached) {
      return null;
    }
    final origem = render.globalToLocal(alvo.localToGlobal(Offset.zero));
    return origem & alvo.size;
  }

  Offset _centro(LadoArena? lado, Size tamanhoArea, {bool noChao = false}) {
    final monstro = lado != LadoArena.criatura;
    final area = _areaLocal(
      monstro ? widget.chaveOrigemMonstro : widget.chaveOrigemCriatura,
    );
    if (area == null) {
      return (monstro ? widget.origemNumeroDano : widget.origemCura).alongSize(
        tamanhoArea,
      );
    }
    return noChao ? area.bottomCenter : area.center;
  }

  @override
  Widget build(BuildContext context) {
    final reduzir = _reduzir;

    return LayoutBuilder(
      builder: (context, constraints) {
        final tamanhoArea = constraints.biggest;
        final centroMonstro = _centro(LadoArena.monstro, tamanhoArea);

        Offset origemNumero(_EntradaNumero entrada) {
          if (entrada.lado != null) {
            return _centro(entrada.lado, tamanhoArea);
          }
          return entrada.tipo == TipoNumeroDano.cura
              ? widget.origemCura.alongSize(tamanhoArea)
              : centroMonstro;
        }

        return Stack(
          fit: StackFit.passthrough,
          clipBehavior: Clip.none,
          children: [
            widget.child,
            for (final explosao in _explosoes)
              Builder(
                key: ValueKey<String>('explosao_${explosao.id}'),
                builder: (context) {
                  final centro = _centro(
                    explosao.lado,
                    tamanhoArea,
                    noChao: explosao.noChao,
                  );
                  return Positioned(
                    left: centro.dx - EfeitoArena.lado / 2,
                    top: centro.dy - EfeitoArena.lado / 2,
                    child: EfeitoArena(
                      tipo: explosao.tipo,
                      semente: explosao.id,
                      forte: explosao.forte,
                      aoConcluir: () {
                        if (!mounted) {
                          return;
                        }
                        setState(() {
                          _explosoes.removeWhere(
                            (item) => item.id == explosao.id,
                          );
                        });
                      },
                    ),
                  );
                },
              ),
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
              Builder(
                key: ValueKey<String>('numero_${entrada.id}'),
                builder: (context) {
                  final origem = origemNumero(entrada);
                  return Positioned(
                    left: origem.dx + entrada.deslocamentoX - 40,
                    top: origem.dy - 24,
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
                            _numeros.removeWhere(
                              (item) => item.id == entrada.id,
                            );
                          });
                        },
                      ),
                    ),
                  );
                },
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

/// Exit outcomes played by [CamadaEfeitosCombate].
enum TipoDesfecho {
  /// The monster was defeated.
  derrotaMonstro,

  /// The monster was tamed.
  domado,

  /// The monster resisted taming (no exit, just a shake).
  resistiu,

  /// The player's creature fainted.
  desmaio,
}

sealed class _PassoEfeito {
  const _PassoEfeito();

  /// Side that lunges before this step lands, if any.
  LadoArena? get atacante => null;
}

final class _PassoGolpe extends _PassoEfeito {
  const _PassoGolpe({required this.valor, required this.burst, this.atacante});

  final int valor;
  final TipoEfeitoArena burst;
  @override
  final LadoArena? atacante;
}

final class _PassoCritico extends _PassoEfeito {
  const _PassoCritico({
    required this.valorDano,
    required this.atingiuMonstro,
    required this.burst,
    this.atacante,
  });

  final int? valorDano;
  final bool atingiuMonstro;
  final TipoEfeitoArena burst;
  @override
  final LadoArena? atacante;
}

final class _PassoDanoHeroi extends _PassoEfeito {
  const _PassoDanoHeroi({
    required this.valor,
    required this.burst,
    this.atacante,
  });

  final int valor;
  final TipoEfeitoArena burst;
  @override
  final LadoArena? atacante;
}

final class _PassoCura extends _PassoEfeito {
  const _PassoCura({required this.valor, required this.lado});

  final int valor;
  final LadoArena lado;
}

final class _PassoEscudo extends _PassoEfeito {
  const _PassoEscudo({required this.lado});

  final LadoArena lado;
}

final class _PassoDesfecho extends _PassoEfeito {
  const _PassoDesfecho(this.tipo);

  final TipoDesfecho tipo;
}

class _EntradaNumero {
  const _EntradaNumero({
    required this.id,
    required this.valor,
    required this.tipo,
    required this.deslocamentoX,
    this.lado,
  });

  final int id;
  final int valor;
  final TipoNumeroDano tipo;
  final double deslocamentoX;

  /// Side the number rises from; null keeps the legacy placement.
  final LadoArena? lado;
}

class _EntradaExplosao {
  const _EntradaExplosao({
    required this.id,
    required this.tipo,
    required this.lado,
    required this.forte,
    required this.noChao,
  });

  final int id;
  final TipoEfeitoArena tipo;
  final LadoArena lado;
  final bool forte;
  final bool noChao;
}

class _EntradaMoedas {
  const _EntradaMoedas({required this.id, this.origemExplicita});

  final int id;
  final Offset? origemExplicita;
}
