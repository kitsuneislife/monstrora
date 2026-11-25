import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/partida.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/ui/jogo/hud.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/mapa/linhas_mapa.dart';
import 'package:masmorra_viva/ui/telas/mapa/no_sala.dart';
import 'package:material_ui/material_ui.dart';

/// Tela do mapa com os 8 andares da masmorra e HUD do herói.
class TelaMapa extends ConsumerStatefulWidget {
  /// Cria a tela do mapa ligada ao [partidaProvider].
  const TelaMapa({super.key});

  @override
  ConsumerState<TelaMapa> createState() => _TelaMapaState();
}

class _TelaMapaState extends ConsumerState<TelaMapa> {
  static const double _alturaAndar = 116.0;

  final ScrollController _scrollController = ScrollController();
  bool _entrandoSala = false;
  int? _ultimoAndarRolado;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _rolarParaAndarAtual();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  int _calcularAndarExibido(Partida partida) {
    final salaAtual = partida.salaAtual;
    if (salaAtual == null) {
      return Regras.andarInicial;
    }
    if (salaAtual.resolvida && salaAtual.andar < Regras.totalAndares) {
      return salaAtual.andar + 1;
    }
    return salaAtual.andar;
  }

  void _rolarParaAndarAtual() {
    final partida = ref.read(partidaProvider);
    if (partida == null || !_scrollController.hasClients) {
      return;
    }
    final andarExibido = _calcularAndarExibido(partida);
    if (_ultimoAndarRolado == andarExibido) {
      return;
    }
    _ultimoAndarRolado = andarExibido;

    final linha = Regras.totalAndares - andarExibido;
    final centroY = linha * _alturaAndar + _alturaAndar / 2;
    final viewport = _scrollController.position.viewportDimension;
    final destino = (centroY - viewport / 2).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    _scrollController.jumpTo(destino);
  }

  EstadoNoSala _estadoDaSala({
    required Sala sala,
    required Sala? salaAtual,
    required List<Sala> alcancaveis,
  }) {
    final ehAtual =
        salaAtual != null &&
        sala.andar == salaAtual.andar &&
        sala.coluna == salaAtual.coluna;
    if (ehAtual) {
      return EstadoNoSala.atual;
    }
    if (alcancaveis.any(
      (s) => s.andar == sala.andar && s.coluna == sala.coluna,
    )) {
      return EstadoNoSala.alcancavel;
    }
    if (sala.resolvida) {
      return EstadoNoSala.feita;
    }
    return EstadoNoSala.bloqueada;
  }

  Future<void> _aoTocarSala(Sala sala) async {
    if (_entrandoSala) {
      return;
    }
    setState(() {
      _entrandoSala = true;
    });
    try {
      await ref.read(partidaProvider.notifier).entrarSalaComConteudo(sala);
      if (!mounted) {
        return;
      }
      await irParaSala(context, sala.tipo);
      if (mounted) {
        _ultimoAndarRolado = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _rolarParaAndarAtual();
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _entrandoSala = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final partida = ref.watch(partidaProvider);
    final semMovimento = reduzirMovimento(context, ref: ref);

    if (partida == null) {
      return const Scaffold(body: FundoMasmorra());
    }

    final andarExibido = _calcularAndarExibido(partida);
    final salaAtual = partida.salaAtual;
    final List<Sala> alcancaveis = partida.terminada
        ? const []
        : salasAlcancaveis(partida.mapa, salaAtual);

    return ProtecaoSaidaPartida(
      aoConfirmarSaida: () => irParaTaverna(context, limparPilha: true),
      child: Scaffold(
        body: FundoMasmorra(
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const HudPartida(),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Espaco.s4,
                        vertical: Espaco.s3,
                      ),
                      child: TextoContornado(
                        'Andar $andarExibido de ${Regras.totalAndares}',
                        contorno: Matizes.navy.edge,
                        tamanho: 22,
                        alinhamento: TextAlign.center,
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: Espaco.s4,
                          vertical: Espaco.s2,
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final largura = math.max(
                              240.0,
                              constraints.maxWidth,
                            );
                            final alturaTotal =
                                _alturaAndar * Regras.totalAndares;

                            return SizedBox(
                              width: largura,
                              height: alturaTotal,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: LinhasMapa(
                                      mapa: partida.mapa,
                                      salaAtual: salaAtual,
                                      salasAlcancaveis: alcancaveis,
                                      alturaAndar: _alturaAndar,
                                    ),
                                  ),
                                  for (
                                    var andar = 1;
                                    andar <= Regras.totalAndares;
                                    andar++
                                  )
                                    Positioned(
                                      left: 0,
                                      top:
                                          (Regras.totalAndares - andar) *
                                          _alturaAndar,
                                      height: _alturaAndar,
                                      child: IgnorePointer(
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            '$andar',
                                            style: const TextStyle(
                                              fontFamily: Fontes.display,
                                              fontSize: 13,
                                              color: Papel.paper4,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  for (final sala in partida.mapa.salas)
                                    _posicionarNoSala(
                                      sala: sala,
                                      largura: largura,
                                      estado: _estadoDaSala(
                                        sala: sala,
                                        salaAtual: salaAtual,
                                        alcancaveis: alcancaveis,
                                      ),
                                      reduzirMovimento: semMovimento,
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const _LegendaMapa(),
                  ],
                ),
                if (_entrandoSala)
                  Positioned.fill(
                    child: ColoredBox(
                      color: Papel.scrim,
                      child: Center(
                        child: TextoContornado(
                          'Entrando na sala…',
                          contorno: Matizes.navy.edge,
                          tamanho: 20,
                          alinhamento: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _posicionarNoSala({
    required Sala sala,
    required double largura,
    required EstadoNoSala estado,
    required bool reduzirMovimento,
  }) {
    final centro = centroDaSala(
      andar: sala.andar,
      coluna: sala.coluna,
      largura: largura,
      alturaAndar: _alturaAndar,
    );
    final ehAtual = estado == EstadoNoSala.atual;
    final diametroBase = sala.tipo == TipoSala.chefe
        ? NoSala.diametroChefe
        : NoSala.diametro;
    final tamanhoCaixa = ehAtual
        ? diametroBase + (Espaco.s1 + Contornos.lg) * 2
        : diametroBase;

    return Positioned(
      left: centro.dx - tamanhoCaixa / 2,
      top: centro.dy - tamanhoCaixa / 2,
      width: tamanhoCaixa,
      height: tamanhoCaixa,
      child: NoSala(
        sala: sala,
        estado: estado,
        reduzirMovimento: reduzirMovimento,
        onTap: estado == EstadoNoSala.alcancavel
            ? () => _aoTocarSala(sala)
            : null,
      ),
    );
  }
}

/// Faixa fixa embaixo do mapa com o que cada ícone de sala significa.
class _LegendaMapa extends StatelessWidget {
  const _LegendaMapa();

  static const _itens = [
    (NomeIcone.combate, 'Luta', Matizes.red),
    (NomeIcone.espada, 'Elite', Matizes.gold),
    (NomeIcone.evento, 'Evento', Matizes.purple),
    (NomeIcone.bau, 'Baú', Matizes.orange),
    (NomeIcone.fogueira, 'Fogueira', Matizes.green),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        Espaco.s3,
        Espaco.s1,
        Espaco.s3,
        Espaco.s2,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: Espaco.s2,
        vertical: Espaco.s2,
      ),
      decoration: BoxDecoration(
        color: Papel.hud,
        borderRadius: BorderRadius.circular(Raios.lg),
        border: Border.all(color: Matizes.navy.edge, width: Contornos.sm),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final (icone, rotulo, matiz) in _itens)
            Flexible(
              child: Semantics(
                label: 'Legenda: $rotulo',
                excludeSemantics: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: matiz.base,
                        border: Border.all(
                          color: matiz.edge,
                          width: Contornos.sm,
                        ),
                      ),
                      child: Center(child: Icone(icone, tamanho: 18)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rotulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: Fontes.texto,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        color: CoresJogo.branco,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
