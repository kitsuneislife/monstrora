import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/recursos.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/entrada_feitico.dart';
import 'package:masmorra_viva/game/feitico.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/monstro.dart';
import 'package:masmorra_viva/game/modelos/status.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/tipos.dart';
import 'package:masmorra_viva/game/tracos.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/servicos/sons.dart';
import 'package:masmorra_viva/servicos/vibracao.dart';
import 'package:masmorra_viva/servicos/voz.dart';
import 'package:masmorra_viva/ui/jogo/efeitos_combate.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/jogo/sprites_criaturas.dart';
import 'package:masmorra_viva/ui/jogo/texto_maquina.dart';
import 'package:masmorra_viva/ui/jogo/tremor.dart';
import 'package:masmorra_viva/ui/kit/barra_status.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/pilula_moeda.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/combate/botoes_combate.dart';
import 'package:masmorra_viva/ui/telas/combate/faixa_equipe.dart';
import 'package:masmorra_viva/ui/telas/combate/fita_chefe.dart';
import 'package:masmorra_viva/ui/telas/combate/folha_feitico.dart';
import 'package:masmorra_viva/ui/telas/combate/folha_troca.dart';
import 'package:masmorra_viva/ui/telas/combate/folha_vitoria.dart';
import 'package:masmorra_viva/ui/telas/combate/intencao_inimigo.dart';
import 'package:material_ui/material_ui.dart';

/// Tela de combate jogável com monstro montado, narração e Feitiço Livre.
class TelaCombate extends ConsumerStatefulWidget {
  /// Cria a tela de combate conectada ao [partidaProvider].
  const TelaCombate({super.key});

  @override
  ConsumerState<TelaCombate> createState() => _TelaCombateState();
}

class _TelaCombateState extends ConsumerState<TelaCombate>
    with TickerProviderStateMixin {
  final GlobalKey _chaveMoeda = GlobalKey();
  final GlobalKey _chaveMonstro = GlobalKey();
  final ControladorMonstro _controladorMonstro = ControladorMonstro();
  final GlobalKey _chaveCriatura = GlobalKey();
  final ControladorMonstro _controladorCriatura = ControladorMonstro();
  final ControladorTremor _controladorTremor = ControladorTremor();
  final ControladorEfeitosCombate _controladorEfeitos =
      ControladorEfeitosCombate();
  final LimitadorEnvio _limitadorEnvio = LimitadorEnvio();
  final Set<int> _fasesExibidas = <int>{};
  late final AnimationController _feedbackController;
  late final Voz _voz;

  bool _folhaFeiticoAberta = false;
  bool _folhaVitoriaAberta = false;
  bool _ouroDisparado = false;
  bool _falaEntradaChefeTocada = false;
  bool _resolvendoTransicao = false;
  bool _navegouFim = false;
  bool _saindoPorFuga = false;
  String? _chaveSugestoes;
  List<String>? _sugestoesCombate;
  String? _feedbackTexto;
  Matiz? _feedbackMatiz;
  String? _narracaoEspecial;

  // While a turn plays out, the bars keep the HP from before the action until
  // the hit lands, and a fainted creature stays on the field until its exit
  // animation ends. All of it is skipped under reduced motion.
  int? _pvMonstroRetido;
  ({int indice, int pv})? _pvCriaturaRetido;
  int? _indiceRetido;
  bool _encenando = false;
  Completer<void>? _desfechoPendente;
  Timer? _timerEncenacao;

  @override
  void initState() {
    super.initState();
    _voz = ref.read(vozProvider);
    _feedbackController = AnimationController(
      vsync: this,
      duration: Tempos.numeroSobe,
    )..addStatusListener(_aoMudarStatusFeedback);
  }

  @override
  void dispose() {
    unawaited(_voz.parar());
    _feedbackController
      ..removeStatusListener(_aoMudarStatusFeedback)
      ..dispose();
    _controladorEfeitos.dispose();
    _controladorTremor.dispose();
    _controladorMonstro.dispose();
    _controladorCriatura.dispose();
    _timerEncenacao?.cancel();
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
    } else {
      irParaMapa(context, substituir: true);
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

  void _agendarSaidaDerrota(PartidaController controlador) {
    if (_navegouFim) {
      return;
    }
    _navegouFim = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _aguardarDesfecho();
      if (!mounted) {
        return;
      }
      unawaited(ref.read(sonsProvider).tocar(EfeitoSonoro.derrota));
      controlador.terminar(vitoria: false);
      irParaFim(context);
    });
  }

  void _agendarFolhaVitoria(
    PartidaController controlador,
    EstadoCombate combate,
    bool reduzirMovimento,
  ) {
    if (_folhaVitoriaAberta) {
      return;
    }
    _folhaVitoriaAberta = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _aguardarDesfecho();
      if (!mounted) {
        return;
      }
      final pendente = controlador.domadaPendente;
      if (pendente != null) {
        final sai = await mostrarFolhaTroca(
          context,
          heroi: combate.heroi,
          elementoInimigo: combate.monstro.elemento,
          reduzirMovimento: reduzirMovimento,
          soltar: pendente,
        );
        if (!mounted) {
          return;
        }
        if (sai == null) {
          controlador.desistirDomada();
        } else {
          controlador.soltarParaDomar(sai);
        }
      }
      if (!_ouroDisparado) {
        _ouroDisparado = true;
        _controladorEfeitos.dispararOuro();
      }
      final ehChefe = combate.monstro.ehChefe;
      if (ehChefe) {
        final falaDerrota = combate.monstro.conteudo.falaDerrota.trim();
        if (falaDerrota.isNotEmpty) {
          unawaited(_voz.falar(falaDerrota));
        }
      }
      final ouro = controlador.ultimoOuroCombate > 0
          ? controlador.ultimoOuroCombate
          : (ehChefe ? Regras.ouroChefe : Regras.ouroMonstro(combate.andar));
      final loot = ehChefe ? null : controlador.ultimoLootCombate;
      final domado = combate.log.any((e) => e.tipo == TipoEventoCombate.domado);

      unawaited(
        mostrarFolhaVitoria(
          context,
          falaDerrota: domado
              ? '${combate.monstro.conteudo.nome} entrou para a equipe.'
              : combate.monstro.conteudo.falaDerrota,
          ouroGanho: ouro,
          ganhoXp: controlador.ultimoGanhoXp,
          marcoColecaoOuro: controlador.ultimoMarcoColecaoOuro,
          ehChefe: ehChefe,
          reduzirMovimento: reduzirMovimento,
          loot: loot,
          onContinuar: () {
            if (!mounted) {
              return;
            }
            Navigator.of(context).pop();
            if (ehChefe) {
              controlador.terminar(vitoria: true);
              irParaFim(context);
              return;
            }
            controlador.resolverSala();
            final nav = Navigator.of(context);
            if (nav.canPop()) {
              nav.pop();
            } else {
              irParaMapa(context, substituir: true);
            }
          },
        ),
      );
    });
  }

  Future<void> _abrirFeiticoLivre(
    PartidaController controlador,
    EstadoCombate combate,
    int semente,
  ) async {
    if (_folhaFeiticoAberta ||
        _resolvendoTransicao ||
        controlador.julgando ||
        controlador.resolvendo ||
        combate.resultado != ResultadoCombate.emAndamento ||
        combate.feiticosRestantes <= 0) {
      return;
    }

    setState(() {
      _narracaoEspecial = null;
      _folhaFeiticoAberta = true;
    });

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
      controlador.limparResultadoFeitico();
      if (mounted) {
        setState(() {
          _folhaFeiticoAberta = false;
        });
      } else {
        _folhaFeiticoAberta = false;
      }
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
      _encenar(
        combate,
        controlador,
        resultado.eventos,
        elementoHeroi: resultado.veredito.elemento,
      );
      _mostrarFeedbackFeitico(resultado);
      final semAnimacao = reduzirMovimento(context);
      _processarEventosPosAcao(
        controlador,
        resultado.eventos,
        semAnimacao: semAnimacao,
        resultadoFeitico: resultado,
      );
    }

    if (estadoPos != null) {
      if (estadoPos.resultado == ResultadoCombate.vitoria) {
        _agendarFolhaVitoria(controlador, estadoPos, reduzirMovimento(context));
      } else if (estadoPos.resultado == ResultadoCombate.derrota) {
        _agendarSaidaDerrota(controlador);
      }
    }
  }

  void _golpear(
    PartidaController controlador,
    int indice, {
    required bool semAnimacao,
  }) {
    if (_encenando) return;
    _limparNarracaoEspecial();
    final antes = controlador.combateAtual;
    final golpes = antes?.heroi.criaturaAtiva.golpes;
    final elemento = golpes != null && indice >= 0 && indice < golpes.length
        ? golpes[indice].elemento
        : Elemento.nenhum;
    final eventos = controlador.golpear(indice);
    _encenar(
      antes,
      controlador,
      eventos,
      elementoHeroi: elemento,
      investida: true,
    );
    _processarEventosPosAcao(controlador, eventos, semAnimacao: semAnimacao);
  }

  void _defender(PartidaController controlador, {required bool semAnimacao}) {
    if (_encenando) return;
    _limparNarracaoEspecial();
    final antes = controlador.combateAtual;
    final eventos = controlador.defender();
    _encenar(antes, controlador, eventos);
    _processarEventosPosAcao(controlador, eventos, semAnimacao: semAnimacao);
  }

  void _usarPocao(PartidaController controlador, {required bool semAnimacao}) {
    if (_encenando) return;
    _limparNarracaoEspecial();
    final antes = controlador.combateAtual;
    final eventos = controlador.usarPocao();
    _encenar(antes, controlador, eventos);
    _processarEventosPosAcao(controlador, eventos, semAnimacao: semAnimacao);
  }

  void _domar(PartidaController controlador, {required bool semAnimacao}) {
    if (_encenando) return;
    _limparNarracaoEspecial();
    final antes = controlador.combateAtual;
    final eventos = controlador.domar();
    _encenar(antes, controlador, eventos);
    _processarEventosPosAcao(controlador, eventos, semAnimacao: semAnimacao);
  }

  Future<void> _abrirTroca(
    PartidaController controlador,
    EstadoCombate combate, {
    required bool semAnimacao,
  }) async {
    if (_folhaFeiticoAberta ||
        _resolvendoTransicao ||
        controlador.julgando ||
        controlador.resolvendo ||
        combate.resultado != ResultadoCombate.emAndamento) {
      return;
    }

    final escolhido = await mostrarFolhaTroca(
      context,
      heroi: combate.heroi,
      elementoInimigo: combate.monstro.elemento,
      reduzirMovimento: semAnimacao,
    );
    if (escolhido == null || !mounted || _encenando) {
      return;
    }

    _limparNarracaoEspecial();
    final antes = controlador.combateAtual;
    final eventos = controlador.trocar(escolhido);
    _encenar(antes, controlador, eventos);
    _processarEventosPosAcao(controlador, eventos, semAnimacao: semAnimacao);
  }

  /// Plays [eventos] in the arena and, with motion on, holds the bars and a
  /// fainted creature back until the matching hit or exit is shown.
  void _encenar(
    EstadoCombate? antes,
    PartidaController controlador,
    List<EventoCombate> eventos, {
    Elemento elementoHeroi = Elemento.nenhum,
    bool investida = false,
  }) {
    final depois = controlador.combateAtual;
    _controladorEfeitos.reproduzirEventos(
      eventos,
      elementoHeroi: elementoHeroi,
      elementoMonstro: antes?.monstro.elemento ?? Elemento.nenhum,
      investidaHeroi: investida,
    );
    if (antes == null ||
        depois == null ||
        eventos.isEmpty ||
        reduzirMovimento(context, ref: ref)) {
      return;
    }

    final equipeAntes = antes.heroi.equipe;
    final equipeDepois = depois.heroi.equipe;
    int? desmaiada;
    if (equipeAntes.length == equipeDepois.length) {
      for (var i = 0; i < equipeDepois.length; i++) {
        if (equipeAntes[i].pv > 0 && equipeDepois[i].pv <= 0) {
          desmaiada = i;
        }
      }
    }
    final indice = desmaiada ?? depois.heroi.ativa;
    final pvAntes = equipeAntes.length == equipeDepois.length
        ? equipeAntes[indice].pv
        : null;
    final terminou =
        depois.resultado == ResultadoCombate.vitoria ||
        depois.resultado == ResultadoCombate.derrota;
    final temDesfecho = eventos.any(
      (e) =>
          e.tipo == TipoEventoCombate.morteMonstro ||
          e.tipo == TipoEventoCombate.domado ||
          e.tipo == TipoEventoCombate.desmaio ||
          e.tipo == TipoEventoCombate.morteHeroi,
    );

    setState(() {
      _encenando = true;
      if (antes.monstro.pv != depois.monstro.pv) {
        _pvMonstroRetido = antes.monstro.pv;
      }
      if (pvAntes != null && pvAntes != equipeDepois[indice].pv) {
        _pvCriaturaRetido = (indice: indice, pv: pvAntes);
      }
      if (desmaiada != null && desmaiada != depois.heroi.ativa) {
        _indiceRetido = desmaiada;
      }
    });
    if (terminou && temDesfecho) {
      _desfechoPendente ??= Completer<void>();
    }
    _timerEncenacao?.cancel();
    _timerEncenacao = Timer(
      temDesfecho
          ? const Duration(milliseconds: 2600)
          : const Duration(milliseconds: 1500),
      _liberarEncenacao,
    );
  }

  void _aoImpacto(LadoArena lado) {
    if (!mounted) return;
    if (lado == LadoArena.monstro && _pvMonstroRetido != null) {
      setState(() => _pvMonstroRetido = null);
    } else if (lado == LadoArena.criatura && _pvCriaturaRetido != null) {
      setState(() => _pvCriaturaRetido = null);
    }
  }

  void _aoDesfecho() {
    if (!mounted) return;
    if (_indiceRetido != null) {
      setState(() => _indiceRetido = null);
    }
    _concluirDesfecho();
  }

  void _liberarEncenacao() {
    _timerEncenacao = null;
    if (!mounted) return;
    setState(() {
      _encenando = false;
      _pvMonstroRetido = null;
      _pvCriaturaRetido = null;
      _indiceRetido = null;
    });
    _concluirDesfecho();
  }

  void _concluirDesfecho() {
    final pendente = _desfechoPendente;
    _desfechoPendente = null;
    if (pendente != null && !pendente.isCompleted) {
      pendente.complete();
    }
  }

  Future<void> _aguardarDesfecho() =>
      _desfechoPendente?.future ?? Future<void>.value();

  void _limparNarracaoEspecial() {
    if (_narracaoEspecial != null) {
      setState(() {
        _narracaoEspecial = null;
      });
    }
  }

  void _processarEventosPosAcao(
    PartidaController controlador,
    List<EventoCombate> eventos, {
    required bool semAnimacao,
    ResultadoFeitico? resultadoFeitico,
  }) {
    if (resultadoFeitico?.fugaBloqueada == true) {
      setState(() {
        _narracaoEspecial = narracaoFugaBloqueada;
      });
    }

    final eventosFase = [
      for (final evento in eventos)
        if (evento.tipo == TipoEventoCombate.trocaFase &&
            evento.fase != null &&
            _fasesExibidas.add(evento.fase!))
          evento,
    ];

    if (eventosFase.isNotEmpty &&
        controlador.combateAtual?.resultado == ResultadoCombate.emAndamento) {
      unawaited(
        _reproduzirTrocasDeFase(
          controlador,
          eventosFase,
          semAnimacao: semAnimacao,
        ),
      );
    }
  }

  Future<void> _reproduzirTrocasDeFase(
    PartidaController controlador,
    List<EventoCombate> eventosFase, {
    required bool semAnimacao,
  }) async {
    if (_resolvendoTransicao) {
      return;
    }
    setState(() {
      _resolvendoTransicao = true;
    });
    controlador.definirResolvendo(true);
    try {
      if (semAnimacao) {
        final falas = [
          for (final evento in eventosFase)
            if (evento.descricao != null && evento.descricao!.trim().isNotEmpty)
              evento.descricao!.trim(),
        ];
        if (falas.isNotEmpty && mounted) {
          setState(() {
            _narracaoEspecial = falas.join('\n');
          });
          unawaited(_voz.falar(falas.join(' ')));
        }
        return;
      }

      for (final evento in eventosFase) {
        await Future<void>.delayed(Tempos.pausaCritico);
        if (!mounted) {
          return;
        }
        _controladorTremor.tremer(
          amplitude: Tremor.amplitudeCritico,
          duracao: Tempos.tremidaCritico,
        );
        await Future<void>.delayed(Tempos.tremidaCritico);
        if (!mounted) {
          return;
        }
        final fala = evento.descricao?.trim();
        if (fala != null && fala.isNotEmpty) {
          setState(() {
            _narracaoEspecial = fala;
          });
          unawaited(_voz.falar(fala));
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _resolvendoTransicao = false;
        });
        controlador.definirResolvendo(false);
      } else {
        _resolvendoTransicao = false;
      }
    }
  }

  String _textoEntradaMonstro(Monstro monstro) {
    final entrada = monstro.conteudo.falaEntrada.trim();
    if (entrada.isNotEmpty) {
      return entrada;
    }
    if (monstro.falasChefe.isNotEmpty) {
      return monstro.falasChefe.first.trim();
    }
    return '';
  }

  void _agendarFalaEntradaChefe(Monstro monstro) {
    if (_falaEntradaChefeTocada || !monstro.ehChefe) {
      return;
    }
    final fala = _textoEntradaMonstro(monstro);
    if (fala.isEmpty) {
      return;
    }
    _falaEntradaChefeTocada = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_voz.falar(fala));
    });
  }

  String _textoNarracao(
    EstadoCombate combate,
    List<EventoCombate> ultimosEventos,
  ) {
    final especial = _narracaoEspecial?.trim();
    if (especial != null && especial.isNotEmpty) {
      return especial;
    }
    final descricoes = <String>[];
    for (final evento in ultimosEventos) {
      final texto = evento.descricao?.trim();
      if (texto != null && texto.isNotEmpty) {
        descricoes.add(texto);
        continue;
      }
      final fallback = switch (evento.tipo) {
        TipoEventoCombate.desmaio =>
          '${combate.heroi.criaturaAtiva.conteudo.nome} desmaiou!',
        TipoEventoCombate.troca =>
          '${combate.heroi.criaturaAtiva.conteudo.nome} entrou em campo!',
        TipoEventoCombate.intencao => IntencaoInimigo.textoDe(combate.intencao),
        _ => null,
      };
      if (fallback != null) {
        descricoes.add(fallback);
      }
    }
    if (descricoes.isEmpty) {
      return _textoEntradaMonstro(combate.monstro);
    }
    return descricoes.join('\n');
  }

  Widget _seloTraco(Traco traco) {
    final nome = nomeTraco(traco);
    final descricao = descricaoTraco(traco);
    return Semantics(
      container: true,
      button: true,
      label: '$nome: $descricao',
      child: Tooltip(
        message: descricao,
        triggerMode: TooltipTriggerMode.tap,
        child: ExcludeSemantics(child: Selo(nome, matiz: Matizes.sky)),
      ),
    );
  }

  List<Widget> _selosStatusMonstro(List<StatusAtivo> lista) {
    return [
      for (final ativo in lista)
        switch (ativo.tipo) {
          TipoStatus.queimando => Selo(
            'Queimando ${ativo.turnosRestantes} '
            '${ativo.turnosRestantes == 1 ? 'turno' : 'turnos'}',
            matiz: Matizes.orange,
          ),
          TipoStatus.atordoado => Selo(
            'Atordoado ${ativo.turnosRestantes} '
            '${ativo.turnosRestantes == 1 ? 'turno' : 'turnos'}',
            matiz: Matizes.gold,
          ),
          TipoStatus.enfraquecido => Selo(
            'Enfraquecido ${ativo.turnosRestantes} '
            '${ativo.turnosRestantes == 1 ? 'turno' : 'turnos'}',
            matiz: Matizes.purple,
          ),
          TipoStatus.escudo => Selo(
            'Escudo ${ativo.valor}',
            matiz: Matizes.sky,
          ),
        },
    ];
  }

  List<Widget> _selosStatusHeroi(EstadoCombate combate) {
    final escudo = combate.heroi.escudoAtual;
    return [
      if (combate.defendendo) const Selo('Defendendo', matiz: Matizes.cloud),
      if (escudo > 0) Selo('Escudo $escudo', matiz: Matizes.sky),
    ];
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
    final meta = ref.watch(metaProvider);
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

    final semMovimento = reduzirMovimento(context, ref: ref);

    if (combate.monstro.ehChefe &&
        combate.resultado == ResultadoCombate.emAndamento) {
      _agendarFalaEntradaChefe(combate.monstro);
    }

    if (!_folhaFeiticoAberta) {
      if (combate.resultado == ResultadoCombate.fuga) {
        _agendarSaidaFuga(controlador);
      } else if (combate.resultado == ResultadoCombate.vitoria) {
        _agendarFolhaVitoria(controlador, combate, semMovimento);
      } else if (combate.resultado == ResultadoCombate.derrota) {
        _agendarSaidaDerrota(controlador);
      }
    }

    final monstro = combate.monstro;
    final heroi = combate.heroi;
    final emAndamento = combate.resultado == ResultadoCombate.emAndamento;
    final acoesHabilitadas =
        emAndamento &&
        !controlador.julgando &&
        !controlador.resolvendo &&
        !_resolvendoTransicao;
    final narracao = _textoNarracao(combate, controlador.ultimosEventos);
    // A fainted creature stays on the field until its exit plays.
    final indiceExibido =
        _indiceRetido != null && _indiceRetido! < heroi.equipe.length
        ? _indiceRetido!
        : heroi.ativa;
    final criaturaExibida = heroi.equipe[indiceExibido];
    final pvCriaturaRetido = _pvCriaturaRetido;
    final pvExibido =
        pvCriaturaRetido != null && pvCriaturaRetido.indice == indiceExibido
        ? pvCriaturaRetido.pv
        : criaturaExibida.pv;
    final selosHeroi = _selosStatusHeroi(combate);

    const estiloNarracao = TextStyle(
      fontFamily: Fontes.texto,
      fontSize: 15,
      height: 1.35,
      color: CoresJogo.tinta,
    );

    final sons = ref.read(sonsProvider);
    final vibracao = ref.read(vibracaoProvider);

    return ProtecaoSaidaPartida(
      aoConfirmarSaida: () => irParaTaverna(context, limparPilha: true),
      child: Scaffold(
        body: FundoMasmorra(
          child: SafeArea(
            child: CamadaEfeitosCombate(
              controlador: _controladorEfeitos,
              controladorMonstro: _controladorMonstro,
              controladorTremor: _controladorTremor,
              chaveAlvoMoeda: _chaveMoeda,
              chaveOrigemMonstro: _chaveMonstro,
              controladorCriatura: _controladorCriatura,
              chaveOrigemCriatura: _chaveCriatura,
              intervaloPassos: Tempos.intervaloTurno,
              investidas: true,
              onImpacto: _aoImpacto,
              onDesfecho: _aoDesfecho,
              reduzirMovimentoOverride: semMovimento,
              onGolpe: () => unawaited(sons.tocar(EfeitoSonoro.golpe)),
              onCritico: () {
                unawaited(sons.tocar(EfeitoSonoro.critico));
                unawaited(vibracao.forte());
              },
              onDanoHeroi: () => unawaited(vibracao.leve()),
              onMoeda: () => unawaited(sons.tocar(EfeitoSonoro.moeda)),
              child: Tremor(
                controlador: _controladorTremor,
                reduzirMovimentoOverride: semMovimento,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Telas altas ganham monstros maiores; a arena ocupa a
                    // sobra em vez de deixar um vão acima dos botões.
                    final alta = constraints.maxHeight >= 720;
                    final tamanhoMonstro = alta ? 164.0 : 112.0;
                    final tamanhoCriatura = alta ? 132.0 : 92.0;
                    final spriteAtiva = spriteCriatura(
                      criaturaExibida.conteudo.nome,
                      costas: true,
                    );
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
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: _PilulaAndar(
                                        texto:
                                            'Andar ${combate.andar} de ${Regras.totalAndares}',
                                      ),
                                    ),
                                    const SizedBox(width: Espaco.s2),
                                    PilulaMoeda(
                                      valor: meta.ouro,
                                      chaveAlvo: _chaveMoeda,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: Espaco.s2),
                                FaixaEquipe(
                                  heroi: heroi,
                                  reduzirMovimento: semMovimento,
                                ),
                                if (monstro.ehChefe) ...[
                                  const SizedBox(height: Espaco.s2),
                                  Center(child: FitaChefe(fase: monstro.fase)),
                                ],
                              ],
                            ),
                            const SizedBox(height: Espaco.s3),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          TextoContornado(
                                            monstro.conteudo.nome,
                                            contorno: monstro.elite
                                                ? Matizes.gold.edge
                                                : Matizes.red.edge,
                                            tamanho: 22,
                                            maxLinhas: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: Espaco.s1),
                                          Wrap(
                                            spacing: Espaco.s1,
                                            runSpacing: Espaco.s1,
                                            children: [
                                              if (monstro.elite)
                                                const Selo(
                                                  'Elite',
                                                  matiz: Matizes.gold,
                                                ),
                                              if (monstro.traco != null)
                                                _seloTraco(monstro.traco!),
                                              Selo(
                                                'Fraca a ${fraquezaDe(monstro.elemento).name}',
                                                matiz: Matizes.orange,
                                              ),
                                              Selo(
                                                monstro.conteudo.personalidade,
                                                matiz: Matizes.purple,
                                              ),
                                              ..._selosStatusMonstro(
                                                monstro.status,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: Espaco.s2),
                                          BarraStatus(
                                            valor:
                                                _pvMonstroRetido ?? monstro.pv,
                                            maximo: monstro.pvMax,
                                            matiz: Matizes.red,
                                            rotulo: monstro.ehChefe
                                                ? 'Vida do chefe'
                                                : 'Vida do monstro',
                                            marcas: monstro.ehChefe
                                                ? const [
                                                    Regras.limiarFase3,
                                                    Regras.limiarFase2,
                                                  ]
                                                : const [],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: Espaco.s2),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 164,
                                          ),
                                          child: IntencaoInimigo(
                                            intencao: combate.intencao,
                                          ),
                                        ),
                                        const SizedBox(height: Espaco.s1),
                                        Stack(
                                          alignment: Alignment.topCenter,
                                          clipBehavior: Clip.none,
                                          children: [
                                            _Chao(
                                              tamanho: tamanhoMonstro,
                                              matiz: monstro.elite
                                                  ? Matizes.gold
                                                  : Matizes.red,
                                              child: MonstroMontado(
                                                key: _chaveMonstro,
                                                aparencia:
                                                    monstro.conteudo.aparencia,
                                                controlador:
                                                    _controladorMonstro,
                                                tamanho: tamanhoMonstro,
                                                semantica:
                                                    monstro.conteudo.nome,
                                                reduzirMovimento: semMovimento,
                                                animarEntrada: true,
                                                sprite: spriteCriatura(
                                                  monstro.conteudo.nome,
                                                ),
                                              ),
                                            ),
                                            if (_feedbackTexto != null &&
                                                _feedbackMatiz != null)
                                              Positioned(
                                                top: 0,
                                                child:
                                                    _construirFeedbackFlutuante(
                                                      semMovimento,
                                                    ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: Espaco.s3),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    _Chao(
                                      tamanho: tamanhoCriatura,
                                      matiz: Matizes.green,
                                      child: SizedBox(
                                        key: _chaveCriatura,
                                        child: Transform.flip(
                                          // The parts face the viewer, so they
                                          // are mirrored; sprites show the
                                          // back.
                                          flipX: spriteAtiva == null,
                                          child: MonstroMontado(
                                            // A new key per creature replays
                                            // the entrance on every swap.
                                            key: ValueKey(indiceExibido),
                                            aparencia: criaturaExibida
                                                .conteudo
                                                .aparencia,
                                            controlador: _controladorCriatura,
                                            tamanho: tamanhoCriatura,
                                            evoluida: criaturaExibida.evoluida,
                                            semantica:
                                                criaturaExibida.conteudo.nome,
                                            reduzirMovimento: semMovimento,
                                            animarEntrada: true,
                                            // Mirrored with the parts, so the
                                            // lunge always heads up and right.
                                            direcaoInvestida: Offset(
                                              spriteAtiva == null
                                                  ? -0.44
                                                  : 0.44,
                                              -0.3,
                                            ),
                                            sprite: spriteAtiva,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: Espaco.s2),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (selosHeroi.isNotEmpty) ...[
                                            Wrap(
                                              spacing: Espaco.s1,
                                              runSpacing: Espaco.s1,
                                              children: selosHeroi,
                                            ),
                                            const SizedBox(height: Espaco.s1),
                                          ],
                                          BarraStatus(
                                            valor: pvExibido,
                                            maximo: heroi.pvMaxDe(
                                              criaturaExibida,
                                            ),
                                            matiz: Matizes.green,
                                            rotulo:
                                                criaturaExibida.conteudo.nome,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: Espaco.s3),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Painel(
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: _folhaFeiticoAberta
                                        ? Text(narracao, style: estiloNarracao)
                                        : TextoMaquina(
                                            narracao,
                                            intervaloPorLetra: semMovimento
                                                ? Duration.zero
                                                : Tempos.letra,
                                            estilo: estiloNarracao,
                                          ),
                                  ),
                                ),
                                const SizedBox(height: Espaco.s3),
                                BotoesCombate(
                                  pocoes: heroi.pocoes,
                                  feiticosRestantes: combate.feiticosRestantes,
                                  totalFeiticos:
                                      controlador.totalFeiticosCombate,
                                  habilitado: acoesHabilitadas,
                                  reduzirMovimento: semMovimento,
                                  mostrarFeitico: ref.watch(
                                    recursosProvider.select(
                                      (r) => r.feiticoLivre,
                                    ),
                                  ),
                                  golpes: heroi.criaturaAtiva.golpes,
                                  recargaForte:
                                      heroi.criaturaAtiva.recargaForte,
                                  elementoInimigo: monstro.elemento,
                                  podeTrocar: heroi.proximaVivaIndex != null,
                                  onAbrirTroca: () => unawaited(
                                    _abrirTroca(
                                      controlador,
                                      combate,
                                      semAnimacao: semMovimento,
                                    ),
                                  ),
                                  onGolpear: (indice) => _golpear(
                                    controlador,
                                    indice,
                                    semAnimacao: semMovimento,
                                  ),
                                  onAtacar: () => _golpear(
                                    controlador,
                                    0,
                                    semAnimacao: semMovimento,
                                  ),
                                  onDefender: () => _defender(
                                    controlador,
                                    semAnimacao: semMovimento,
                                  ),
                                  onUsarPocao: () => _usarPocao(
                                    controlador,
                                    semAnimacao: semMovimento,
                                  ),
                                  onAbrirFeitico: () => _abrirFeiticoLivre(
                                    controlador,
                                    combate,
                                    semente,
                                  ),
                                  chanceDomar: controlador.chanceDomarAtual,
                                  onDomar: monstro.ehChefe
                                      ? null
                                      : () => _domar(
                                          controlador,
                                          semAnimacao: semMovimento,
                                        ),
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
          ),
        ),
      ),
    );
  }
}

/// Pílula do HUD com o andar atual.
class _PilulaAndar extends StatelessWidget {
  const _PilulaAndar({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          Espaco.s2,
          Espaco.s1,
          Espaco.s3,
          Espaco.s1,
        ),
        decoration: BoxDecoration(
          color: Papel.hud,
          borderRadius: BorderRadius.circular(Raios.pill),
          border: Border.all(
            color: Matizes.purple.top.withValues(alpha: 0.5),
            width: Contornos.sm,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icone(NomeIcone.chefe, tamanho: 20),
            const SizedBox(width: Espaco.s2),
            Flexible(
              child: Text(
                texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: Fontes.texto,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: CoresJogo.branco,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chão sob um combatente: sombra oval com um brilho na cor do lado.
class _Chao extends StatelessWidget {
  const _Chao({
    required this.tamanho,
    required this.matiz,
    required this.child,
  });

  final double tamanho;
  final Matiz matiz;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.none,
      children: [
        Positioned(
          bottom: -tamanho * 0.04,
          child: IgnorePointer(
            child: Container(
              width: tamanho * 0.9,
              height: tamanho * 0.16,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.all(
                  Radius.elliptical(tamanho * 0.45, tamanho * 0.08),
                ),
                color: Matizes.navy.shade.withValues(alpha: 0.7),
                boxShadow: [
                  BoxShadow(
                    color: matiz.base.withValues(alpha: 0.4),
                    blurRadius: 14,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
