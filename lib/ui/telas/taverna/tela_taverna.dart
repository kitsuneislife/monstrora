import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/pilula_moeda.dart';
import 'package:masmorra_viva/ui/kit/seta.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/kit/toast.dart';
import 'package:masmorra_viva/ui/telas/codex/tela_codex.dart';
import 'package:masmorra_viva/ui/telas/taverna/aba_descer.dart';
import 'package:masmorra_viva/ui/telas/taverna/aba_melhorias.dart';
import 'package:masmorra_viva/ui/telas/taverna/barra_abas.dart';
import 'package:material_ui/material_ui.dart';

export 'package:masmorra_viva/ui/telas/taverna/barra_abas.dart' show AbaTaverna;

/// Hub entre partidas (ver `docs/knowledge/estudo-ui.md`): topo com recorde e
/// ouro, três abas embaixo (Melhorias, Descer, Bestiário) e Descer no centro.
class TelaTaverna extends ConsumerStatefulWidget {
  /// Cria o hub aberto em [abaInicial].
  const TelaTaverna({super.key, this.abaInicial = AbaTaverna.descer});

  /// Aba exibida ao abrir.
  final AbaTaverna abaInicial;

  @override
  ConsumerState<TelaTaverna> createState() => _TelaTavernaState();
}

class _TelaTavernaState extends ConsumerState<TelaTaverna> {
  late AbaTaverna _aba = widget.abaInicial;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final metaCtrl = ref.read(metaProvider.notifier);
      if (metaCtrl.deveAvisarOuroMantido) {
        metaCtrl.marcarAvisoOuroMantidoExibido();
        mostrarToast(context, 'Seu ouro ficou com você', matiz: Matizes.gold);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final semMovimento = reduzirMovimento(context, ref: ref);
    final conteudo = switch (_aba) {
      AbaTaverna.melhorias => AbaMelhorias(semMovimento: semMovimento),
      AbaTaverna.descer => AbaDescer(semMovimento: semMovimento),
      AbaTaverna.bestiario => const TelaCodex(embutida: true),
    };

    return Scaffold(
      body: FundoMasmorra(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _TopoHub(),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: semMovimento ? Duration.zero : Tempos.pop,
                        switchInCurve: Curves.easeOutCubic,
                        transitionBuilder: (filho, animacao) => FadeTransition(
                          opacity: animacao,
                          child: SlideTransition(
                            position: Tween(
                              begin: const Offset(0, 0.03),
                              end: Offset.zero,
                            ).animate(animacao),
                            child: filho,
                          ),
                        ),
                        child: KeyedSubtree(
                          key: ValueKey(_aba),
                          child: conteudo,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            BarraAbas(
              selecionada: _aba,
              semMovimento: semMovimento,
              aoSelecionar: (aba) => setState(() => _aba = aba),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopoHub extends ConsumerWidget {
  const _TopoHub();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ouro = ref.watch(metaProvider.select((m) => m.ouro));
    final recorde = ref.watch(metaProvider.select((m) => m.recorde));
    final podeVoltar = Navigator.of(context).canPop();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Espaco.s3,
        Espaco.s3,
        Espaco.s3,
        Espaco.s2,
      ),
      child: Row(
        children: [
          if (podeVoltar) ...[
            Chunk(
              matiz: Matizes.navy,
              raio: Raios.pill,
              lip: Lip.sm,
              semantica: 'Voltar',
              padding: const EdgeInsets.all(Espaco.s3),
              onTap: () => voltar(context),
              child: const Seta(DirecaoSeta.esquerda),
            ),
            const SizedBox(width: Espaco.s2),
          ],
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                label:
                    'Recorde: andar ${recorde.maiorAndar} de '
                    '${Regras.totalAndares}',
                excludeSemantics: true,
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
                      const Icone(NomeIcone.chefe, tamanho: 26),
                      const SizedBox(width: Espaco.s2),
                      Flexible(
                        child: TextoContornado(
                          'Andar ${recorde.maiorAndar}/${Regras.totalAndares}',
                          contorno: Matizes.navy.edge,
                          tamanho: 16,
                          maxLinhas: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: Espaco.s2),
          PilulaMoeda(valor: ouro),
        ],
      ),
    );
  }
}
