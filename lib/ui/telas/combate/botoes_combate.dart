import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/tipos.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/selo_elemento.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

/// Conjunto dos botões de ação do combate (golpes da ativa, Defender, Trocar, Item e Feitiço Livre).
class BotoesCombate extends StatefulWidget {
  /// Cria os controles de ação do combate ativo.
  const BotoesCombate({
    super.key,
    required this.pocoes,
    required this.feiticosRestantes,
    required this.totalFeiticos,
    required this.habilitado,
    required this.reduzirMovimento,
    required this.onAtacar,
    required this.onDefender,
    required this.onUsarPocao,
    required this.onAbrirFeitico,
    this.golpes = const [],
    this.recargaForte = 0,
    this.elementoInimigo = Elemento.nenhum,
    this.onGolpear,
    this.podeTrocar = false,
    this.onAbrirTroca,
    this.chanceDomar,
    this.onDomar,
    this.mostrarFeitico = true,
  });

  /// Quantidade de poções disponíveis para o botão **Item**.
  final int pocoes;

  /// Cargas restantes de **Feitiço Livre** neste combate.
  final int feiticosRestantes;

  /// Total máximo de cargas de **Feitiço Livre** por combate.
  final int totalFeiticos;

  /// Controla se os botões de ação estão ativos (desativado em `resolvendo`/`julgando`).
  final bool habilitado;

  /// Desativa o pulso contínuo do botão **Feitiço Livre** quando verdadeiro.
  final bool reduzirMovimento;

  /// Controla se o botão **Feitiço Livre** é exibido na barra de ações.
  final bool mostrarFeitico;

  /// Ação disparada ao tocar em **Atacar** (fallback quando [golpes] está vazio).
  final VoidCallback onAtacar;

  /// Ação disparada ao tocar em **Defender**.
  final VoidCallback onDefender;

  /// Ação disparada ao tocar em **Item**.
  final VoidCallback onUsarPocao;

  /// Ação disparada ao tocar em **Feitiço Livre**.
  final VoidCallback onAbrirFeitico;

  /// Golpes disponíveis da criatura ativa.
  final List<Golpe> golpes;

  /// Turnos restantes de recarga do golpe forte da ativa.
  final int recargaForte;

  /// Elemento do inimigo atual para calcular selos "Forte" e "Fraco".
  final Elemento elementoInimigo;

  /// Ação disparada ao tocar no botão do golpe [indice].
  final void Function(int indice)? onGolpear;

  /// Indica se existe outra criatura viva na equipe para trocar.
  final bool podeTrocar;

  /// Ação disparada ao tocar em **Trocar** para abrir a folha da equipe.
  final VoidCallback? onAbrirTroca;

  /// Chance atual de domar o inimigo, ou `null` quando não dá para domar.
  final double? chanceDomar;

  /// Ação disparada ao tocar em **Domar**; sem ela o botão não aparece.
  final VoidCallback? onDomar;

  @override
  State<BotoesCombate> createState() => _BotoesCombateState();
}

class _BotoesCombateState extends State<BotoesCombate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulsoController;
  late final Animation<double> _escalaPulso;
  bool _animacoesDesabilitadas = false;

  bool get _feiticoAtivo =>
      widget.mostrarFeitico &&
      widget.habilitado &&
      widget.feiticosRestantes > 0;

  @override
  void initState() {
    super.initState();
    _pulsoController = AnimationController(
      vsync: this,
      duration: Tempos.respiracao,
    );
    _escalaPulso = Tween<double>(begin: 1.0, end: 1.03).animate(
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
  void didUpdateWidget(covariant BotoesCombate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.habilitado != widget.habilitado ||
        oldWidget.feiticosRestantes != widget.feiticosRestantes ||
        oldWidget.reduzirMovimento != widget.reduzirMovimento ||
        oldWidget.mostrarFeitico != widget.mostrarFeitico) {
      _sincronizarPulso();
    }
  }

  void _sincronizarPulso() {
    final devePulsar =
        _feiticoAtivo && !widget.reduzirMovimento && !_animacoesDesabilitadas;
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

  Widget _botaoBasico({
    required String rotulo,
    required NomeIcone icone,
    required Matiz matiz,
    required bool habilitado,
    required VoidCallback onTap,
  }) {
    final contorno = habilitado ? matiz.edge : Matizes.desabilitado.edge;
    return Expanded(
      child: Chunk(
        matiz: matiz,
        habilitado: habilitado,
        semantica: rotulo,
        padding: const EdgeInsets.symmetric(
          horizontal: Espaco.s1,
          vertical: Espaco.s2,
        ),
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icone(icone, tamanho: 18),
            const SizedBox(height: Espaco.s1),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: TextoContornado(
                rotulo,
                contorno: contorno,
                tamanho: 13,
                alinhamento: TextAlign.center,
                maxLinhas: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _botaoGolpe(Golpe golpe, int indice) {
    final emRecarga = golpe.ehForte && widget.recargaForte > 0;
    final habilitado = widget.habilitado && !emRecarga;
    final mult = multiplicadorTipo(golpe.elemento, widget.elementoInimigo);
    final seloTipo = mult > 1 ? 'Forte' : (mult < 1 ? 'Fraco' : null);
    final matiz = golpe.elemento == Elemento.nenhum
        ? Matizes.sky
        : matizElemento(golpe.elemento);
    final contorno = habilitado ? matiz.edge : Matizes.desabilitado.edge;
    final textoElemento = rotuloElemento(golpe.elemento);
    final textoRecarga =
        '${widget.recargaForte} ${widget.recargaForte == 1 ? 'turno' : 'turnos'}';
    final semantica = emRecarga
        ? '${golpe.nome}, em recarga por $textoRecarga'
        : (seloTipo != null ? '${golpe.nome}, $seloTipo' : golpe.nome);

    return Expanded(
      child: Chunk(
        matiz: matiz,
        habilitado: habilitado,
        semantica: semantica,
        padding: const EdgeInsets.symmetric(
          horizontal: Espaco.s2,
          vertical: Espaco.s2,
        ),
        onTap: () => widget.onGolpear!(indice),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextoContornado(
              golpe.nome,
              contorno: contorno,
              tamanho: 13,
              alinhamento: TextAlign.center,
              maxLinhas: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: Espaco.s1),
            Text(
              emRecarga ? 'Recarga: $textoRecarga' : textoElemento,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: Fontes.texto,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: habilitado ? CoresJogo.branco : Papel.tinta2,
              ),
            ),
            if (!emRecarga && seloTipo != null) ...[
              const SizedBox(height: Espaco.s1),
              Selo(seloTipo, matiz: mult > 1 ? Matizes.green : Matizes.red),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rotuloFeitico =
        'Feitiço Livre · ${widget.feiticosRestantes} de ${widget.totalFeiticos}';
    final contornoFeitico = _feiticoAtivo
        ? Matizes.purple.edge
        : Matizes.desabilitado.edge;

    final botaoFeitico = Chunk(
      matiz: Matizes.purple,
      habilitado: _feiticoAtivo,
      semantica: rotuloFeitico,
      padding: const EdgeInsets.symmetric(
        horizontal: Espaco.s4,
        vertical: Espaco.s3,
      ),
      onTap: widget.onAbrirFeitico,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icone(NomeIcone.feitico, tamanho: 20),
          const SizedBox(width: Espaco.s2),
          Flexible(
            child: TextoContornado(
              rotuloFeitico,
              contorno: contornoFeitico,
              tamanho: 15,
              alinhamento: TextAlign.center,
              maxLinhas: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    final semAnimacao = widget.reduzirMovimento || _animacoesDesabilitadas;
    final usaGolpes = widget.golpes.isNotEmpty && widget.onGolpear != null;

    final acoesSecundarias = <Widget>[
      _botaoBasico(
        rotulo: 'Defender',
        icone: NomeIcone.defender,
        matiz: Matizes.cloud,
        habilitado: widget.habilitado,
        onTap: widget.onDefender,
      ),
      if (widget.onAbrirTroca != null)
        _botaoBasico(
          rotulo: 'Trocar',
          icone: NomeIcone.combate,
          matiz: Matizes.sky,
          habilitado: widget.habilitado && widget.podeTrocar,
          onTap: widget.onAbrirTroca!,
        ),
      _botaoBasico(
        rotulo: 'Item (${widget.pocoes})',
        icone: NomeIcone.item,
        matiz: Matizes.green,
        habilitado: widget.habilitado && widget.pocoes > 0,
        onTap: widget.onUsarPocao,
      ),
      if (widget.onDomar != null)
        _botaoBasico(
          rotulo: widget.chanceDomar == null
              ? 'Domar'
              : 'Domar ${(widget.chanceDomar! * 100).round()}%',
          icone: NomeIcone.criatividade,
          matiz: Matizes.gold,
          habilitado: widget.habilitado && widget.chanceDomar != null,
          onTap: widget.onDomar!,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (usaGolpes) ...[
          Row(
            children: [
              for (var i = 0; i < widget.golpes.length; i++) ...[
                if (i > 0) const SizedBox(width: Espaco.s2),
                _botaoGolpe(widget.golpes[i], i),
              ],
            ],
          ),
          const SizedBox(height: Espaco.s2),
          Row(
            children: [
              for (var i = 0; i < acoesSecundarias.length; i++) ...[
                if (i > 0) const SizedBox(width: Espaco.s2),
                acoesSecundarias[i],
              ],
            ],
          ),
        ] else
          Row(
            children: [
              _botaoBasico(
                rotulo: 'Atacar',
                icone: NomeIcone.atacar,
                matiz: Matizes.sky,
                habilitado: widget.habilitado,
                onTap: widget.onAtacar,
              ),
              for (final acao in acoesSecundarias) ...[
                const SizedBox(width: Espaco.s2),
                acao,
              ],
            ],
          ),
        if (widget.mostrarFeitico) ...[
          const SizedBox(height: Espaco.s2),
          AnimatedBuilder(
            animation: _pulsoController,
            builder: (context, child) {
              final escala = semAnimacao || !_feiticoAtivo
                  ? 1.0
                  : _escalaPulso.value;
              return Transform.scale(scale: escala, child: child);
            },
            child: botaoFeitico,
          ),
        ],
      ],
    );
  }
}
