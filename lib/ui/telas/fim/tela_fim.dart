import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/recursos.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/resumo.dart';
import 'package:masmorra_viva/ui/jogo/estrelas.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fita.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

/// Tela de encerramento da partida (vitória ou derrota), resumo e recordes.
class TelaFim extends ConsumerStatefulWidget {
  /// Cria a tela de fim, opcionalmente recebendo [resumoOverride] para testes.
  const TelaFim({super.key, this.resumoOverride});

  /// Resumo explícito opcional para renderização isolada em testes.
  final ResumoFim? resumoOverride;

  @override
  ConsumerState<TelaFim> createState() => _TelaFimState();
}

class _TelaFimState extends ConsumerState<TelaFim> {
  ResumoFim? _resumoCapturado;

  @override
  void initState() {
    super.initState();
    if (widget.resumoOverride != null) {
      return;
    }

    final controlador = ref.read(partidaProvider.notifier);
    final partida = ref.read(partidaProvider);
    final combate = controlador.combateAtual;
    final venceu =
        combate != null &&
        combate.monstro.ehChefe &&
        combate.resultado == ResultadoCombate.vitoria;

    _resumoCapturado =
        controlador.ultimoResumoFim ??
        (partida != null
            ? montarResumoFim(
                partida: partida,
                vitoria: venceu,
                metaAnterior: ref.read(metaProvider),
                feiticos: controlador.feiticosLancados,
                andarFallback: combate?.andar,
              )
            : null);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      controlador.terminar();
      controlador.apagarPartidaSalva();
    });
  }

  @override
  Widget build(BuildContext context) {
    final meta = ref.watch(metaProvider);
    final semMovimento = reduzirMovimento(context, ref: ref);
    final resumo =
        widget.resumoOverride ??
        _resumoCapturado ??
        ResumoFim(
          vitoria: false,
          andarAlcancado: 0,
          monstrosDerrotados: 0,
          ouroGanho: 0,
          novoRecorde: false,
          novoRecordeAndar: false,
          novoRecordeFeitico: false,
          maiorAndarRecorde: meta.recorde.maiorAndar,
        );

    final matizPrincipal = resumo.vitoria ? Matizes.gold : Matizes.red;
    final mostrarFeitico = ref.watch(
      recursosProvider.select((r) => r.feiticoLivre),
    );
    final melhorFeitico = resumo.melhorFeitico;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          irParaTaverna(context, limparPilha: true);
        }
      },
      child: Scaffold(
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
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (resumo.novoRecorde) ...[
                              const Center(
                                child: Fita(
                                  'Novo recorde',
                                  matiz: Matizes.gold,
                                ),
                              ),
                              const SizedBox(height: Espaco.s3),
                            ],
                            TextoContornado(
                              resumo.titulo,
                              contorno: matizPrincipal.edge,
                              tamanho: 30,
                              alinhamento: TextAlign.center,
                            ),
                            const SizedBox(height: Espaco.s4),
                            Painel(
                              titulo: resumo.vitoria
                                  ? 'Vitória'
                                  : 'Resumo da descida',
                              matizTitulo: matizPrincipal,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _LinhaResumo(
                                    rotulo: 'Andar alcançado',
                                    valor:
                                        '${resumo.andarAlcancado} de ${Regras.totalAndares}',
                                  ),
                                  const SizedBox(height: Espaco.s2),
                                  _LinhaResumo(
                                    rotulo: 'Monstros derrotados',
                                    valor: '${resumo.monstrosDerrotados}',
                                  ),
                                  const SizedBox(height: Espaco.s2),
                                  _LinhaResumoWidget(
                                    rotulo: 'Ouro ganho',
                                    valor: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icone(
                                          NomeIcone.ouro,
                                          tamanho: 18,
                                        ),
                                        const SizedBox(width: Espaco.s1),
                                        Text(
                                          '${resumo.ouroGanho}',
                                          style: const TextStyle(
                                            fontFamily: Fontes.display,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                            color: CoresJogo.tinta,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: Espaco.s2),
                                  _LinhaResumo(
                                    rotulo: 'Recorde',
                                    valor: 'Andar ${resumo.maiorAndarRecorde}',
                                  ),
                                  if (mostrarFeitico &&
                                      melhorFeitico != null) ...[
                                    const SizedBox(height: Espaco.s4),
                                    Container(
                                      height: Contornos.sm,
                                      color: Papel.paper3,
                                    ),
                                    const SizedBox(height: Espaco.s3),
                                    const Text(
                                      'Melhor feitiço',
                                      style: TextStyle(
                                        fontFamily: Fontes.display,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                        color: Papel.tinta2,
                                      ),
                                    ),
                                    const SizedBox(height: Espaco.s1),
                                    Text(
                                      melhorFeitico.texto,
                                      style: const TextStyle(
                                        fontFamily: Fontes.texto,
                                        fontSize: 16,
                                        height: 1.35,
                                        color: CoresJogo.tinta,
                                      ),
                                    ),
                                    const SizedBox(height: Espaco.s2),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Estrelas(
                                        criatividade:
                                            melhorFeitico.criatividade,
                                        tamanho: 26,
                                        reduzirMovimento: semMovimento,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: Espaco.s5),
                            Chunk(
                              matiz: Matizes.gold,
                              lip: Lip.lg,
                              semantica: 'Voltar à Taverna',
                              onTap: () =>
                                  irParaTaverna(context, limparPilha: true),
                              child: TextoContornado(
                                'Voltar à Taverna',
                                contorno: Matizes.gold.edge,
                                tamanho: 18,
                                alinhamento: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _LinhaResumo extends StatelessWidget {
  const _LinhaResumo({required this.rotulo, required this.valor});

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return _LinhaResumoWidget(
      rotulo: rotulo,
      valor: Text(
        valor,
        style: const TextStyle(
          fontFamily: Fontes.display,
          fontWeight: FontWeight.w700,
          fontSize: 16,
          color: CoresJogo.tinta,
        ),
      ),
    );
  }
}

class _LinhaResumoWidget extends StatelessWidget {
  const _LinhaResumoWidget({required this.rotulo, required this.valor});

  final String rotulo;
  final Widget valor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            rotulo,
            style: const TextStyle(
              fontFamily: Fontes.texto,
              fontSize: 15,
              color: Papel.tinta2,
            ),
          ),
        ),
        const SizedBox(width: Espaco.s2),
        valor,
      ],
    );
  }
}
