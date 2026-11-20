import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/kit/barra_status.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

/// Tela de combate jogável com monstro montado a partir do conteúdo gerado.
class TelaCombate extends ConsumerStatefulWidget {
  /// Cria a tela de combate conectada ao [partidaProvider].
  const TelaCombate({super.key});

  @override
  ConsumerState<TelaCombate> createState() => _TelaCombateState();
}

class _TelaCombateState extends ConsumerState<TelaCombate> {
  static const double _tamanhoMonstro = 160;

  final ControladorMonstro _controladorMonstro = ControladorMonstro();
  bool _dialogoAberto = false;

  @override
  void dispose() {
    _controladorMonstro.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    ref.watch(partidaProvider);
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

    if (combate.resultado == ResultadoCombate.vitoria ||
        combate.resultado == ResultadoCombate.derrota) {
      _agendarDialogoFim(combate);
    }

    final monstro = combate.monstro;
    final heroi = combate.heroi;
    final emAndamento = combate.resultado == ResultadoCombate.emAndamento;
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
                          Center(
                            child: MonstroMontado(
                              aparencia: monstro.conteudo.aparencia,
                              controlador: _controladorMonstro,
                              tamanho: _tamanhoMonstro,
                              semantica: monstro.conteudo.nome,
                            ),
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
                                habilitado: emAndamento,
                                onTap: () => _atacar(controlador),
                              ),
                              const SizedBox(width: Espaco.s2),
                              _botaoAcao(
                                rotulo: 'Defender',
                                matiz: Matizes.cloud,
                                habilitado: emAndamento,
                                onTap: controlador.defender,
                              ),
                              const SizedBox(width: Espaco.s2),
                              _botaoAcao(
                                rotulo: 'Item (${heroi.pocoes})',
                                matiz: Matizes.green,
                                habilitado: emAndamento && heroi.pocoes > 0,
                                onTap: controlador.usarPocao,
                              ),
                            ],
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
