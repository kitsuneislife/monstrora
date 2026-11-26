import 'dart:async';
import 'dart:math' as math;

import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/config_ia.dart';
import 'package:masmorra_viva/ui/jogo/encaixes_monstro.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

/// One-shot reactions a [MonstroMontado] can play.
enum ReacaoMonstro {
  /// Squash and white flash on being hit.
  golpe,

  /// Lunge toward the opponent.
  investida,

  /// Flash, squash down and fade out (fainted or defeated).
  derrota,

  /// Golden glow, shrink and float away (tamed).
  domar,

  /// Quick head shake (resisted taming).
  sacudida,
}

/// Controlador imperativo para disparar reações visuais em [MonstroMontado].
class ControladorMonstro extends ChangeNotifier {
  int _contadorGolpes = 0;
  ReacaoMonstro? _ultimaReacao;

  /// Quantidade de golpes disparados desde a criação do controlador.
  int get contadorGolpes => _contadorGolpes;

  /// Most recent reaction requested, or null before the first one.
  ReacaoMonstro? get ultimaReacao => _ultimaReacao;

  /// Dispara a reação de impacto (squash + flash branco) no monstro.
  void golpe() {
    _contadorGolpes++;
    _disparar(ReacaoMonstro.golpe);
  }

  /// Lunges toward the opponent; the hit lands at [Tempos.impactoInvestida].
  void investir() => _disparar(ReacaoMonstro.investida);

  /// Plays the faint/defeat exit. The creature stays hidden afterwards.
  void derrotar() => _disparar(ReacaoMonstro.derrota);

  /// Plays the tame exit. The creature stays hidden afterwards.
  void domar() => _disparar(ReacaoMonstro.domar);

  /// Shakes the creature, as when it resists taming.
  void sacudir() => _disparar(ReacaoMonstro.sacudida);

  void _disparar(ReacaoMonstro reacao) {
    _ultimaReacao = reacao;
    notifyListeners();
  }
}

/// Renderiza um monstro modular montado em camadas a partir de [AparenciaMonstro].
///
/// Camadas do [Stack], estritamente nesta ordem:
/// 1. Pernas (esquerda e direita)
/// 2. Braços (esquerdo e direito)
/// 3. Corpo
/// 4. Boca
/// 5. Olhos (esquerdo e direito, com piscada periódica)
/// 6. Chifres/ornamentos (esquerdo e direito, quando diferente de `nenhum`)
class MonstroMontado extends StatefulWidget {
  /// Cria um monstro montado com [aparencia] e [tamanho] em pixels lógicos.
  const MonstroMontado({
    super.key,
    required this.aparencia,
    this.controlador,
    this.tamanho = 160,
    this.montagemLivreOverride,
    this.semantica,
    this.reduzirMovimento,
    this.evoluida = false,
    this.sprite,
    this.direcaoInvestida = const Offset(-0.32, 0.22),
    this.animarEntrada = false,
  });

  /// Peças e cor que compõem o monstro.
  final AparenciaMonstro aparencia;

  /// Controlador opcional para disparar [ControladorMonstro.golpe].
  final ControladorMonstro? controlador;

  /// Dimensão do quadrado onde o monstro é montado.
  final double tamanho;

  /// Sobrescreve a flag global [montagemLivre] (útil em testes e na vitrine).
  final bool? montagemLivreOverride;

  /// Rótulo de acessibilidade opcional para leitores de tela.
  final String? semantica;

  /// Sobrescreve a preferência global de reduzir movimento quando informado.
  final bool? reduzirMovimento;

  /// Quando verdadeiro, desenha a criatura 10% maior (evoluída no nível 4).
  final bool evoluida;

  /// Asset path of a full-body sprite. When set, it is drawn instead of the
  /// layered parts (which stay as the fallback if the asset fails to load).
  final String? sprite;

  /// Where the lunge goes, as a fraction of [tamanho] (screen axes).
  final Offset direcaoInvestida;

  /// Pops the creature in when it first appears.
  final bool animarEntrada;

  @override
  State<MonstroMontado> createState() => _MonstroMontadoState();
}

class _MonstroMontadoState extends State<MonstroMontado>
    with TickerProviderStateMixin {
  static const Duration _intervaloPisca = Duration(seconds: 4);
  static const double _escalaRespiracaoMax = 1.02;
  static const double _escalaOlhoFechadoY = 0.08;
  static const double _escalaGolpeX = 1.15;
  static const double _escalaGolpeY = 0.85;

  late final AnimationController _respiracaoController;
  late final Animation<double> _respiracaoEscala;

  late final AnimationController _piscaController;
  late final Animation<double> _piscaEscalaY;

  late final AnimationController _golpeController;
  late final Animation<double> _golpeEscalaX;
  late final Animation<double> _golpeEscalaY;

  late final AnimationController _investidaController;
  late final AnimationController _desfechoController;
  late final AnimationController _sacudidaController;
  late final AnimationController _entradaController;
  ReacaoMonstro _desfecho = ReacaoMonstro.derrota;

  Timer? _timerPisca;
  Timer? _timerFlash;
  bool _flashAtivo = false;
  bool _reduzirMovimento = false;
  bool _entradaIniciada = false;

  @override
  void initState() {
    super.initState();

    _respiracaoController = AnimationController(
      vsync: this,
      duration: Tempos.respiracao,
    );
    _respiracaoEscala = Tween<double>(begin: 1.0, end: _escalaRespiracaoMax)
        .animate(
          CurvedAnimation(
            parent: _respiracaoController,
            curve: Curves.easeInOut,
          ),
        );

    _piscaController = AnimationController(vsync: this, duration: Tempos.toque);
    _piscaEscalaY = Tween<double>(begin: 1.0, end: _escalaOlhoFechadoY).animate(
      CurvedAnimation(parent: _piscaController, curve: Curves.easeInOut),
    );
    _piscaController.addStatusListener(_aoMudarStatusPisca);

    _golpeController = AnimationController(
      vsync: this,
      duration: Tempos.squash,
    );
    _golpeEscalaX = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: _escalaGolpeX,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: _escalaGolpeX,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 60,
      ),
    ]).animate(_golpeController);

    _golpeEscalaY = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: _escalaGolpeY,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: _escalaGolpeY,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 60,
      ),
    ]).animate(_golpeController);

    _investidaController = AnimationController(
      vsync: this,
      duration: Tempos.investida,
    );
    _desfechoController = AnimationController(
      vsync: this,
      duration: Tempos.desfecho,
    );
    _sacudidaController = AnimationController(
      vsync: this,
      duration: Tempos.sacudida,
    );
    _entradaController = AnimationController(
      vsync: this,
      duration: Tempos.entrada,
      value: 1,
    );

    widget.controlador?.addListener(_aoReceberGolpe);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduzirMovimento = reduzirMovimento(
      context,
      preferencia: widget.reduzirMovimento,
    );
    _sincronizarAnimacoesOciosas();
    if (!_entradaIniciada) {
      _entradaIniciada = true;
      if (widget.animarEntrada && !_reduzirMovimento) {
        _entradaController.forward(from: 0);
      }
    }
  }

  @override
  void didUpdateWidget(covariant MonstroMontado oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controlador != widget.controlador) {
      oldWidget.controlador?.removeListener(_aoReceberGolpe);
      widget.controlador?.addListener(_aoReceberGolpe);
    }
    if (oldWidget.reduzirMovimento != widget.reduzirMovimento) {
      _reduzirMovimento = reduzirMovimento(
        context,
        preferencia: widget.reduzirMovimento,
      );
      _sincronizarAnimacoesOciosas();
    }
  }

  @override
  void dispose() {
    widget.controlador?.removeListener(_aoReceberGolpe);
    _timerPisca?.cancel();
    _timerFlash?.cancel();
    _piscaController.removeStatusListener(_aoMudarStatusPisca);
    _respiracaoController.dispose();
    _piscaController.dispose();
    _golpeController.dispose();
    _investidaController.dispose();
    _desfechoController.dispose();
    _sacudidaController.dispose();
    _entradaController.dispose();
    super.dispose();
  }

  void _aoMudarStatusPisca(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      _piscaController.reverse();
    }
  }

  void _sincronizarAnimacoesOciosas() {
    if (_reduzirMovimento) {
      _respiracaoController.stop();
      _respiracaoController.value = 0;
      _timerPisca?.cancel();
      _timerPisca = null;
      _piscaController.stop();
      _piscaController.value = 0;
      _golpeController.stop();
      _golpeController.value = 0;
      _investidaController.value = 0;
      _sacudidaController.value = 0;
      _entradaController.value = 1;
      return;
    }

    if (!_respiracaoController.isAnimating) {
      _respiracaoController.repeat(reverse: true);
    }
    _timerPisca ??= Timer.periodic(_intervaloPisca, (_) {
      if (!mounted || _reduzirMovimento) return;
      _piscaController.forward(from: 0);
    });
  }

  void _aoReceberGolpe() {
    if (!mounted) return;
    final reacao = widget.controlador?.ultimaReacao ?? ReacaoMonstro.golpe;
    if (reacao != ReacaoMonstro.golpe) {
      _reagir(reacao);
      return;
    }
    if (!_reduzirMovimento) {
      _golpeController.forward(from: 0);
    }
    _timerFlash?.cancel();
    setState(() => _flashAtivo = true);
    _timerFlash = Timer(Tempos.flash, () {
      if (!mounted) return;
      setState(() => _flashAtivo = false);
    });
  }

  void _reagir(ReacaoMonstro reacao) {
    // Under reduced motion the HP bars and text tell the story; skip it.
    if (_reduzirMovimento) return;
    switch (reacao) {
      case ReacaoMonstro.investida:
        _investidaController.forward(from: 0);
      case ReacaoMonstro.sacudida:
        _sacudidaController.forward(from: 0);
      case ReacaoMonstro.derrota:
      case ReacaoMonstro.domar:
        setState(() => _desfecho = reacao);
        _desfechoController.forward(from: 0);
      case ReacaoMonstro.golpe:
        break;
    }
  }

  /// Lunge distance along [MonstroMontado.direcaoInvestida] at [t]:
  /// a short wind-up back, a fast dash, a beat at the target, then home.
  static double _avancoInvestida(double t) {
    const recuo = -0.18;
    if (t < 0.3) return recuo * Curves.easeOut.transform(t / 0.3);
    if (t < 0.45) {
      final k = Curves.easeIn.transform((t - 0.3) / 0.15);
      return recuo + (1 - recuo) * k;
    }
    if (t < 0.58) return 1;
    return 1 - Curves.easeInOut.transform((t - 0.58) / 0.42);
  }

  static double _intervalo(double t, double inicio, double fim) =>
      ((t - inicio) / (fim - inicio)).clamp(0.0, 1.0);

  AparenciaMonstro get _aparenciaEfetiva {
    final usarLivre = widget.montagemLivreOverride ?? montagemLivre;
    return usarLivre ? widget.aparencia : aplicarPlanoB(widget.aparencia);
  }

  double get _tamanhoEfetivo =>
      widget.evoluida ? widget.tamanho * 1.1 : widget.tamanho;

  Widget _parteCentralizada(PontoEncaixe ponto, String caminho) {
    final tamanho = _tamanhoEfetivo;
    final lado = ponto.escala * tamanho;
    return Positioned(
      left: ponto.x * tamanho - lado / 2,
      top: ponto.y * tamanho - lado / 2,
      width: lado,
      height: lado,
      child: Image.asset(caminho, fit: BoxFit.contain),
    );
  }

  Widget _parteAncoradaTopo(
    PontoEncaixe ponto,
    String caminho, {
    required bool espelhar,
  }) {
    final tamanho = _tamanhoEfetivo;
    final lado = ponto.escala * tamanho;
    final imagem = Image.asset(
      caminho,
      fit: BoxFit.contain,
      alignment: Alignment.topLeft,
    );
    return Positioned(
      left: espelhar ? ponto.x * tamanho - lado : ponto.x * tamanho,
      top: ponto.y * tamanho,
      width: lado,
      height: lado,
      child: espelhar ? Transform.flip(flipX: true, child: imagem) : imagem,
    );
  }

  Widget _parteAncoradaBase(
    PontoEncaixe ponto,
    String caminho, {
    required bool espelhar,
  }) {
    final tamanho = _tamanhoEfetivo;
    final lado = ponto.escala * tamanho;
    final imagem = Image.asset(
      caminho,
      fit: BoxFit.contain,
      alignment: Alignment.bottomLeft,
    );
    return Positioned(
      left: espelhar ? ponto.x * tamanho - lado : ponto.x * tamanho,
      top: ponto.y * tamanho - lado,
      width: lado,
      height: lado,
      child: espelhar ? Transform.flip(flipX: true, child: imagem) : imagem,
    );
  }

  Widget _olho(PontoEncaixe ponto, String caminho) {
    final tamanho = _tamanhoEfetivo;
    final lado = ponto.escala * tamanho;
    return Positioned(
      left: ponto.x * tamanho - lado / 2,
      top: ponto.y * tamanho - lado / 2,
      width: lado,
      height: lado,
      child: AnimatedBuilder(
        animation: _piscaController,
        builder: (context, child) {
          final escalaY = _reduzirMovimento ? 1.0 : _piscaEscalaY.value;
          return Transform.scale(scaleY: escalaY, child: child);
        },
        child: Image.asset(caminho, fit: BoxFit.contain),
      ),
    );
  }

  Widget _pilhaDePartes() {
    final aparencia = _aparenciaEfetiva;
    final encaixe = encaixesPorCorpo[aparencia.corpo]!;
    final cor = aparencia.cor;
    final caminhoPerna = aparencia.pernas.caminho(cor);
    final caminhoBraco = aparencia.bracos.caminho(cor);
    final caminhoCorpo = aparencia.corpo.caminho(cor);
    final caminhoChifre = aparencia.chifres.caminho(cor);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 1. Pernas (esquerda e direita).
        _parteAncoradaTopo(encaixe.pernaEsquerda, caminhoPerna, espelhar: true),
        _parteAncoradaTopo(encaixe.pernaDireita, caminhoPerna, espelhar: false),

        // 2. Braços (esquerdo e direito).
        _parteAncoradaTopo(encaixe.bracoEsquerdo, caminhoBraco, espelhar: true),
        _parteAncoradaTopo(encaixe.bracoDireito, caminhoBraco, espelhar: false),

        // 3. Corpo.
        _parteCentralizada(encaixe.corpo, caminhoCorpo),

        // 4. Boca.
        _parteCentralizada(encaixe.boca, aparencia.boca.caminho),

        // 5. Olhos (esquerdo e direito).
        _olho(encaixe.olhoEsquerdo, aparencia.olhos.caminho),
        _olho(encaixe.olhoDireito, aparencia.olhos.caminho),

        // 6. Chifres/ornamentos (esquerdo e direito), se houver.
        if (caminhoChifre != null) ...[
          _parteAncoradaBase(
            encaixe.chifreEsquerdo,
            caminhoChifre,
            espelhar: true,
          ),
          _parteAncoradaBase(
            encaixe.chifreDireito,
            caminhoChifre,
            espelhar: false,
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget pilha = widget.sprite == null
        ? _pilhaDePartes()
        : Image.asset(
            widget.sprite!,
            fit: BoxFit.contain,
            alignment: Alignment.bottomCenter,
            errorBuilder: (context, error, stack) => _pilhaDePartes(),
          );

    final conteudoComFlash = _flashAtivo
        ? ColorFiltered(
            colorFilter: const ColorFilter.mode(
              CoresJogo.branco,
              BlendMode.srcATop,
            ),
            child: pilha,
          )
        : pilha;

    return Semantics(
      image: true,
      label: widget.semantica ?? 'Monstro',
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: _tamanhoEfetivo,
          child: AnimatedBuilder(
            animation: Listenable.merge([
              _respiracaoController,
              _golpeController,
              _investidaController,
              _desfechoController,
              _sacudidaController,
              _entradaController,
            ]),
            builder: (context, child) => _transformar(child!),
            child: conteudoComFlash,
          ),
        ),
      ),
    );
  }

  Widget _transformar(Widget child) {
    if (_reduzirMovimento) {
      return Transform(
        alignment: Alignment.bottomCenter,
        transform: Matrix4.identity(),
        child: child,
      );
    }
    final lado = _tamanhoEfetivo;
    final respiracao = _respiracaoEscala.value;
    var escalaX = respiracao * _golpeEscalaX.value;
    var escalaY = respiracao * _golpeEscalaY.value;
    var dx = 0.0;
    var dy = 0.0;
    var opacidade = 1.0;
    Color? tinta;

    // Lunge, with a crouch on the wind-up and a stretch on the dash.
    final avanco = _avancoInvestida(_investidaController.value);
    dx += widget.direcaoInvestida.dx * lado * avanco;
    dy += widget.direcaoInvestida.dy * lado * avanco;
    if (avanco < 0) {
      escalaY *= 1 + avanco * 0.4;
      escalaX *= 1 - avanco * 0.3;
    } else if (_investidaController.isAnimating) {
      escalaX *= 1 + 0.06 * avanco;
    }

    // Resisted taming: a damped side to side shake.
    final s = _sacudidaController.value;
    if (s > 0 && s < 1) {
      dx += math.sin(s * math.pi * 6) * (1 - s) * 0.08 * lado;
    }

    // Pop-in: falls a little and overshoots its size.
    final e = _entradaController.value;
    if (e < 1) {
      final k = Curves.easeOutBack.transform(e);
      escalaX *= 0.55 + 0.45 * k;
      escalaY *= 0.55 + 0.45 * k;
      dy -= (1 - Curves.easeOutCubic.transform(e)) * 0.14 * lado;
      opacidade *= _intervalo(e, 0, 0.35);
    }

    // Exit (fainted, defeated or tamed). Holds the last frame when done.
    final d = _desfechoController.value;
    if (d > 0) {
      if (_desfecho == ReacaoMonstro.domar) {
        final k = Curves.easeInCubic.transform(_intervalo(d, 0.25, 1));
        tinta = Matizes.gold.top.withValues(
          alpha: 0.85 * _intervalo(d, 0, 0.25),
        );
        escalaX *= 1 - 0.75 * k;
        escalaY *= 1 - 0.75 * k;
        dy -= 0.3 * lado * k;
        opacidade *= 1 - _intervalo(d, 0.6, 1);
      } else {
        final k = Curves.easeInCubic.transform(_intervalo(d, 0.15, 1));
        final brilho = d < 0.15 ? 1.0 : 1 - _intervalo(d, 0.15, 0.45);
        if (brilho > 0) {
          tinta = CoresJogo.branco.withValues(alpha: 0.9 * brilho);
        }
        escalaX *= 1 + 0.25 * k;
        escalaY *= 1 - 0.8 * k;
        dy += 0.04 * lado * k;
        opacidade *= 1 - _intervalo(d, 0.35, 1);
      }
    }

    Widget conteudo = child;
    if (tinta != null && tinta.a > 0) {
      conteudo = ColorFiltered(
        colorFilter: ColorFilter.mode(tinta, BlendMode.srcATop),
        child: conteudo,
      );
    }
    if (opacidade < 1) {
      conteudo = Opacity(
        opacity: opacidade.clamp(0.0, 1.0),
        alwaysIncludeSemantics: true,
        child: conteudo,
      );
    }
    return Transform(
      alignment: Alignment.bottomCenter,
      transform: Matrix4.diagonal3Values(escalaX, escalaY, 1.0)
        ..setTranslationRaw(dx, dy, 0),
      child: conteudo,
    );
  }
}

/// Tela de debug para inspecionar encaixes, sortear aparências e testar golpes.
class VitrineMonstros extends StatefulWidget {
  /// Cria a vitrine com semente inicial opcional para sorteios reprodutíveis.
  const VitrineMonstros({super.key, this.sementeInicial = 42});

  /// Semente usada no [Rng] interno da vitrine.
  final int sementeInicial;

  @override
  State<VitrineMonstros> createState() => _VitrineMonstrosState();
}

class _VitrineMonstrosState extends State<VitrineMonstros> {
  late final Rng _rng;
  late final ControladorMonstro _controlador;
  late AparenciaMonstro _aparencia;
  bool _montagemLivre = montagemLivre;

  @override
  void initState() {
    super.initState();
    _rng = Rng(widget.sementeInicial);
    _controlador = ControladorMonstro();
    _aparencia = _gerarAparencia();
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  AparenciaMonstro _gerarAparencia() {
    return AparenciaMonstro(
      corpo: _rng.escolher(CorpoMonstro.values),
      cor: _rng.escolher(CorMonstro.values),
      olhos: _rng.escolher(OlhosMonstro.values),
      boca: _rng.escolher(BocaMonstro.values),
      bracos: _rng.escolher(BracosMonstro.values),
      pernas: _rng.escolher(PernasMonstro.values),
      chifres: _rng.escolher(ChifresMonstro.values),
    );
  }

  void _sortear() {
    setState(() => _aparencia = _gerarAparencia());
  }

  void _alternarModo() {
    setState(() => _montagemLivre = !_montagemLivre);
  }

  Matiz _matizDaCor(CorMonstro cor) => switch (cor) {
    CorMonstro.verde => Matizes.green,
    CorMonstro.azul => Matizes.sky,
    CorMonstro.vermelho => Matizes.red,
    CorMonstro.amarelo => Matizes.gold,
    CorMonstro.roxo => Matizes.purple,
    CorMonstro.branco => Matizes.cloud,
  };

  String _rotuloCor(CorMonstro cor) => switch (cor) {
    CorMonstro.verde => 'Verde',
    CorMonstro.azul => 'Azul',
    CorMonstro.vermelho => 'Vermelho',
    CorMonstro.amarelo => 'Amarelo',
    CorMonstro.roxo => 'Roxo',
    CorMonstro.branco => 'Branco',
  };

  @override
  Widget build(BuildContext context) {
    final efetiva = _montagemLivre ? _aparencia : aplicarPlanoB(_aparencia);

    return Scaffold(
      backgroundColor: CoresJogo.noiteBase,
      body: FundoMasmorra(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Espaco.s4),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextoContornado(
                      'Vitrine de monstros',
                      contorno: Matizes.navy.edge,
                      tamanho: 24,
                    ),
                    const SizedBox(height: Espaco.s3),
                    MonstroMontado(
                      aparencia: _aparencia,
                      controlador: _controlador,
                      tamanho: 180,
                      montagemLivreOverride: _montagemLivre,
                      semantica: 'Monstro sorteado na vitrine',
                    ),
                    const SizedBox(height: Espaco.s3),
                    Wrap(
                      spacing: Espaco.s2,
                      runSpacing: Espaco.s2,
                      alignment: WrapAlignment.center,
                      children: [
                        Selo(
                          'Corpo ${efetiva.corpo.name.toUpperCase()}',
                          matiz: Matizes.sky,
                        ),
                        Selo(
                          _rotuloCor(efetiva.cor),
                          matiz: _matizDaCor(efetiva.cor),
                        ),
                        Selo(
                          _montagemLivre ? 'Montagem livre' : 'Plano B',
                          matiz: _montagemLivre
                              ? Matizes.purple
                              : Matizes.orange,
                        ),
                      ],
                    ),
                    const SizedBox(height: Espaco.s3),
                    Painel(
                      titulo: 'Peças ativas',
                      matizTitulo: Matizes.navy,
                      padding: const EdgeInsets.all(Espaco.s3),
                      child: SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          spacing: Espaco.s4,
                          runSpacing: Espaco.s1,
                          children: [
                            Text('Olhos: ${efetiva.olhos.name}'),
                            Text('Boca: ${efetiva.boca.name}'),
                            Text('Braços: ${efetiva.bracos.name}'),
                            Text('Pernas: ${efetiva.pernas.name}'),
                            Text('Chifres: ${efetiva.chifres.name}'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: Espaco.s3),
                    Wrap(
                      spacing: Espaco.s3,
                      runSpacing: Espaco.s3,
                      alignment: WrapAlignment.center,
                      children: [
                        Chunk(
                          matiz: Matizes.purple,
                          onTap: _sortear,
                          semantica: 'Sortear nova aparência',
                          child: TextoContornado(
                            'Sortear',
                            contorno: Matizes.purple.edge,
                            tamanho: 18,
                          ),
                        ),
                        Chunk(
                          matiz: Matizes.red,
                          onTap: _controlador.golpe,
                          semantica: 'Aplicar golpe no monstro',
                          child: TextoContornado(
                            'Golpe',
                            contorno: Matizes.red.edge,
                            tamanho: 18,
                          ),
                        ),
                        Chunk(
                          matiz: Matizes.sky,
                          onTap: _alternarModo,
                          semantica: 'Alternar entre montagem livre e plano B',
                          child: TextoContornado(
                            _montagemLivre ? 'Usar plano B' : 'Usar livre',
                            contorno: Matizes.sky.edge,
                            tamanho: 18,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
