import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/entrada_feitico.dart';
import 'package:masmorra_viva/game/feitico.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/kit/barra_status.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/combate/folha_feitico.dart';
import 'package:material_ui/material_ui.dart';

/// Tela de combate jogável com monstro montado a partir do conteúdo gerado.
class TelaCombate extends ConsumerStatefulWidget {
  /// Cria a tela de combate conectada ao [partidaProvider].
  const TelaCombate({super.key});

  @override
  ConsumerState<TelaCombate> createState() => _TelaCombateState();
}

class _TelaCombateState extends ConsumerState<TelaCombate>
    with SingleTickerProviderStateMixin {
  static const double _tamanhoMonstro = 160;

  final ControladorMonstro _controladorMonstro = ControladorMonstro();
  final LimitadorEnvio _limitadorEnvio = LimitadorEnvio();
  late final AnimationController _feedbackController;

  bool _dialogoAberto = false;
  bool _folhaFeiticoAberta = false;
  bool _saindoPorFuga = false;
  String? _chaveSugestoes;
  List<String>? _sugestoesCombate;
  String? _feedbackTexto;
  Matiz? _feedbackMatiz;

  @override
  void initState() {
    super.initState();
    _feedbackController = AnimationController(
      vsync: this,
      duration: Tempos.numeroSobe,
    )..addStatusListener(_aoMudarStatusFeedback);
  }

  @override
  void dispose() {
    _feedbackController
      ..removeStatusListener(_aoMudarStatusFeedback)
      ..dispose();
    _controladorMonstro.dispose();
    super.dispose();
  }

  void _aoMudarStatusFeedback(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() {
        _feedbackTexto = null;
        _feedbackMatiz = null;
      });
    }
  }

  void _mostrarFeedbackFeitico(ResultadoFeitico resultado) {
    final resumo = _resumoFeedbackFeitico(resultado);
    setState(() {
      _feedbackTexto = resumo.texto;
      _feedbackMatiz = resumo.matiz;
    });
    _feedbackController.forward(from: 0);
  }

  ({String texto, Matiz matiz}) _resumoFeedbackFeitico(
    ResultadoFeitico resultado,
  ) {
    return switch (resultado.efeitoAplicado) {
      EfeitoFeitico.dano || EfeitoFeitico.congelar => (
        texto: '-${resultado.valor} PV',
        matiz: resultado.critico ? Matizes.gold : Matizes.red,
      ),
      EfeitoFeitico.cura => (
        texto: '+${resultado.valor} PV',
        matiz: Matizes.green,
      ),
      EfeitoFeitico.escudo => (
        texto: '+${resultado.valor} Escudo',
        matiz: Matizes.sky,
      ),
      EfeitoFeitico.queimar => (texto: 'Queimando', matiz: Matizes.orange),
      EfeitoFeitico.atordoar => (texto: 'Atordoado', matiz: Matizes.gold),
      EfeitoFeitico.enfraquecer => (
        texto: 'Enfraquecido',
        matiz: Matizes.purple,
      ),
      EfeitoFeitico.fugir => (texto: 'Fuga', matiz: Matizes.sky),
      EfeitoFeitico.nada => (
        texto: resultado.fugaBloqueada ? 'Fuga bloqueada' : 'Sem efeito',
        matiz: resultado.fugaBloqueada ? Matizes.orange : Matizes.cloud,
      ),
    };
  }

  void _sairPorFuga(PartidaController controlador) {
    if (_saindoPorFuga) {
      return;
    }
    _saindoPorFuga = true;
    controlador.resolverSala();
    final navegacao = Navigator.of(context);
    if (navegacao.canPop()) {
      navegacao.pop();
    }
  }

  void _agendarSaidaFuga(PartidaController controlador) {
    if (_saindoPorFuga) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _sairPorFuga(controlador);
    });
  }

  Future<void> _abrirFeiticoLivre(
    PartidaController controlador,
    EstadoCombate combate,
    int semente,
  ) async {
    if (_folhaFeiticoAberta ||
        controlador.julgando ||
        combate.resultado != ResultadoCombate.emAndamento ||
        combate.feiticosRestantes <= 0) {
      return;
    }

    _folhaFeiticoAberta = true;
    ResultadoFeitico? resultado;
    try {
      final chave =
          '$semente:${combate.andar}:${combate.monstro.conteudo.nome}';
      if (_chaveSugestoes != chave || _sugestoesCombate == null) {
        final bundle = DefaultAssetBundle.of(context);
        final catalogo = await carregarSugestoesFeitico(bundle: bundle);
        if (!mounted) {
          return;
        }
        final rng = Rng(semente + combate.andar * 97);
        _chaveSugestoes = chave;
        _sugestoesCombate = sortearSugestoes(catalogo, rng);
      }
      if (!mounted) {
        return;
      }

      final totalFeiticos = controlador.totalFeiticosCombate;
      final feiticoAtual = math.max(
        1,
        totalFeiticos - combate.feiticosRestantes + 1,
      );

      controlador.limparResultadoFeitico();
      resultado = await mostrarFolhaFeitico(
        context,
        feiticoAtual: feiticoAtual,
        totalFeiticos: totalFeiticos,
        sugestoes: _sugestoesCombate!,
        limitador: _limitadorEnvio,
        onLancar: controlador.lancarFeitico,
      );
      resultado ??= controlador.ultimoResultadoFeitico;
    } finally {
      _folhaFeiticoAberta = false;
      controlador.limparResultadoFeitico();
    }

    if (!mounted) {
      return;
    }

    final estadoPos = controlador.combateAtual;
    if (estadoPos?.resultado == ResultadoCombate.fuga) {
      _sairPorFuga(controlador);
      return;
    }

    if (resultado != null) {
      final atingiuMonstro = resultado.eventos.any(
        (evento) =>
            evento.tipo == TipoEventoCombate.danoNoMonstro ||
            evento.tipo == TipoEventoCombate.critico,
      );
      if (atingiuMonstro) {
        _controladorMonstro.golpe();
      }
      _mostrarFeedbackFeitico(resultado);
    }

    if (estadoPos != null &&
        (estadoPos.resultado == ResultadoCombate.vitoria ||
            estadoPos.resultado == ResultadoCombate.derrota)) {
      _agendarDialogoFim(estadoPos);
    }
  }

  void _atacar(PartidaController controlador) {
    final eventos = controlador.atacar();
    final atingiuMonstro = eventos.any(
      (evento) =>
          evento.tipo == TipoEventoCombate.danoNoMonstro ||
          evento.tipo == TipoEventoCombate.critico,
    );
    if (atingiuMonstro) {
      _controladorMonstro.golpe();
    }
  }

  String _textoNarracao(
    EstadoCombate combate,
    List<EventoCombate> ultimosEventos,
  ) {
    final descricoes = [
      for (final evento in ultimosEventos)
        if (evento.descricao != null && evento.descricao!.trim().isNotEmpty)
          evento.descricao!.trim(),
    ];
    if (descricoes.isEmpty) {
      return combate.monstro.conteudo.falaEntrada;
    }
    return descricoes.join('\n');
  }

  void _agendarDialogoFim(EstadoCombate combate) {
    if (_dialogoAberto) {
      return;
    }
    _dialogoAberto = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _mostrarDialogoFim(combate);
    });
  }

  Future<void> _mostrarDialogoFim(EstadoCombate combate) {
    final venceu = combate.resultado == ResultadoCombate.vitoria;
    final titulo = venceu ? 'Vitória' : 'Derrota';
    final mensagem = venceu
        ? combate.monstro.conteudo.falaDerrota
        : 'Você caiu no andar ${combate.andar}.';

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(titulo),
          content: Text(mensagem),
          actions: [
            TextButton(
              onPressed: () {
                ref.read(partidaProvider.notifier).terminar();
                Navigator.of(dialogContext).pop();
                if (mounted) {
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Voltar ao início'),
            ),
          ],
        );
      },
    );
  }

  Widget _botaoAcao({
    required String rotulo,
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
          horizontal: Espaco.s2,
          vertical: Espaco.s3,
        ),
        onTap: onTap,
        child: TextoContornado(
          rotulo,
          contorno: contorno,
          tamanho: 14,
          alinhamento: TextAlign.center,
          maxLinhas: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Widget _botaoFeiticoLivre({
    required PartidaController controlador,
    required EstadoCombate combate,
    required int semente,
    required bool habilitado,
  }) {
    final total = controlador.totalFeiticosCombate;
    final rotulo = 'Feitiço Livre · ${combate.feiticosRestantes} de $total';
    final contorno = habilitado
        ? Matizes.purple.edge
        : Matizes.desabilitado.edge;
    return Chunk(
      matiz: Matizes.purple,
      habilitado: habilitado,
      semantica: rotulo,
      padding: const EdgeInsets.symmetric(
        horizontal: Espaco.s4,
        vertical: Espaco.s3,
      ),
      onTap: () => _abrirFeiticoLivre(controlador, combate, semente),
      child: TextoContornado(
        rotulo,
        contorno: contorno,
        tamanho: 15,
        alinhamento: TextAlign.center,
        maxLinhas: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _construirFeedbackFlutuante(bool animacoesDesabilitadas) {
    final texto = _feedbackTexto!;
    final matiz = _feedbackMatiz!;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _feedbackController,
        builder: (context, child) {
          final t = _feedbackController.value;
          final deslocamento = animacoesDesabilitadas
              ? Offset.zero
              : Offset(0, 12 - 30 * Curves.easeOut.transform(t));
          final opacidade = animacoesDesabilitadas
              ? (t < 1.0 ? 1.0 : 0.0)
              : (t < 0.7 ? 1.0 : (1.0 - (t - 0.7) / 0.3).clamp(0.0, 1.0));
          return Transform.translate(
            offset: deslocamento,
            child: Opacity(opacity: opacidade, child: child),
          );
        },
        child: Selo(texto, matiz: matiz),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final semente = ref.watch(partidaProvider)?.semente ?? 42;
    final controlador = ref.read(partidaProvider.notifier);
    final combate = controlador.combateAtual;

    if (combate == null) {
      if (controlador.carregandoSala) {
        return Scaffold(
          body: FundoMasmorra(
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(Espaco.s4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: CoresJogo.branco),
                      const SizedBox(height: Espaco.s4),
                      TextoContornado(
                        'A masmorra está se formando…',
                        contorno: Matizes.navy.edge,
                        tamanho: 20,
                        alinhamento: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }
      return const Scaffold(body: FundoMasmorra());
    }

    if (!_folhaFeiticoAberta) {
      if (combate.resultado == ResultadoCombate.fuga) {
        _agendarSaidaFuga(controlador);
      } else if (combate.resultado == ResultadoCombate.vitoria ||
          combate.resultado == ResultadoCombate.derrota) {
        _agendarDialogoFim(combate);
      }
    }

    final monstro = combate.monstro;
    final heroi = combate.heroi;
    final emAndamento = combate.resultado == ResultadoCombate.emAndamento;
    final julgando = controlador.julgando;
    final acoesHabilitadas = emAndamento && !julgando;
    final animacoesDesabilitadas =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final narracao = _textoNarracao(combate, controlador.ultimosEventos);

    return Scaffold(
      body: FundoMasmorra(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(Espaco.s4),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(
                      0.0,
                      constraints.maxHeight - Espaco.s4 * 2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            'Andar ${combate.andar} de ${Regras.totalAndares}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: Fontes.texto,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: CoresJogo.branco,
                            ),
                          ),
                          const SizedBox(height: Espaco.s2),
                          TextoContornado(
                            monstro.conteudo.nome,
                            contorno: Matizes.red.edge,
                            tamanho: 26,
                            alinhamento: TextAlign.center,
                          ),
                          const SizedBox(height: Espaco.s2),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: Espaco.s2,
                            runSpacing: Espaco.s2,
                            children: [
                              Selo(
                                'Fraca a ${monstro.conteudo.fraqueza.name}',
                                matiz: Matizes.orange,
                              ),
                              Selo(
                                monstro.conteudo.personalidade,
                                matiz: Matizes.purple,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: Espaco.s4),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Stack(
                            alignment: Alignment.topCenter,
                            clipBehavior: Clip.none,
                            children: [
                              Center(
                                child: MonstroMontado(
                                  aparencia: monstro.conteudo.aparencia,
                                  controlador: _controladorMonstro,
                                  tamanho: _tamanhoMonstro,
                                  semantica: monstro.conteudo.nome,
                                ),
                              ),
                              if (_feedbackTexto != null &&
                                  _feedbackMatiz != null)
                                Positioned(
                                  top: 0,
                                  child: _construirFeedbackFlutuante(
                                    animacoesDesabilitadas,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: Espaco.s3),
                          BarraStatus(
                            valor: monstro.pv,
                            maximo: monstro.pvMax,
                            matiz: Matizes.red,
                            rotulo: 'Vida do monstro',
                          ),
                        ],
                      ),
                      const SizedBox(height: Espaco.s4),
                      Painel(
                        child: Text(
                          narracao,
                          style: const TextStyle(
                            fontFamily: Fontes.texto,
                            fontSize: 15,
                            height: 1.35,
                            color: CoresJogo.tinta,
                          ),
                        ),
                      ),
                      const SizedBox(height: Espaco.s4),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          BarraStatus(
                            valor: heroi.pv,
                            maximo: heroi.pvMax,
                            matiz: Matizes.green,
                            rotulo: 'Sua vida',
                          ),
                          const SizedBox(height: Espaco.s3),
                          Row(
                            children: [
                              _botaoAcao(
                                rotulo: 'Atacar',
                                matiz: Matizes.sky,
                                habilitado: acoesHabilitadas,
                                onTap: () => _atacar(controlador),
                              ),
                              const SizedBox(width: Espaco.s2),
                              _botaoAcao(
                                rotulo: 'Defender',
                                matiz: Matizes.cloud,
                                habilitado: acoesHabilitadas,
                                onTap: controlador.defender,
                              ),
                              const SizedBox(width: Espaco.s2),
                              _botaoAcao(
                                rotulo: 'Item (${heroi.pocoes})',
                                matiz: Matizes.green,
                                habilitado:
                                    acoesHabilitadas && heroi.pocoes > 0,
                                onTap: controlador.usarPocao,
                              ),
                            ],
                          ),
                          const SizedBox(height: Espaco.s2),
                          _botaoFeiticoLivre(
                            controlador: controlador,
                            combate: combate,
                            semente: semente,
                            habilitado:
                                acoesHabilitadas &&
                                combate.feiticosRestantes > 0,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
