import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/ui/kit/barra_status.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/pilula_moeda.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/telas/mochila/folha_mochila.dart';
import 'package:material_ui/material_ui.dart';

/// Barra superior reutilizável com vida, ouro, atributos e acesso à mochila.
class HudPartida extends ConsumerWidget {
  /// Cria o HUD conectado ao [partidaProvider] e ao [metaProvider].
  const HudPartida({
    super.key,
    this.aoAbrirMochila,
    this.mostrarMochila = true,
    this.chaveMoeda,
  });

  /// Ação chamada ao tocar no botão da mochila.
  final VoidCallback? aoAbrirMochila;

  /// Controla se o botão de mochila é exibido no HUD.
  final bool mostrarMochila;

  /// Chave global opcional repassada para a [PilulaMoeda].
  final GlobalKey? chaveMoeda;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partida = ref.watch(partidaProvider);
    if (partida == null) {
      return const SizedBox.shrink();
    }

    final meta = ref.watch(metaProvider);
    final combateAtual = ref.read(partidaProvider.notifier).combateAtual;
    final combateEmAndamento =
        combateAtual != null &&
        combateAtual.resultado == ResultadoCombate.emAndamento;
    final heroi = partida.heroi;
    final aoAbrir = aoAbrirMochila ?? () => mostrarFolhaMochila(context);

    return Container(
      padding: const EdgeInsets.all(Espaco.s3),
      decoration: BoxDecoration(
        color: Papel.hud,
        border: Border(
          bottom: BorderSide(color: Matizes.navy.edge, width: Contornos.md),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: BarraStatus(
                  valor: heroi.pv,
                  maximo: heroi.pvMax,
                  matiz: Matizes.green,
                  rotulo: 'Vida do herói',
                ),
              ),
              const SizedBox(width: Espaco.s2),
              PilulaMoeda(valor: meta.ouro, chaveAlvo: chaveMoeda),
              if (mostrarMochila) ...[
                const SizedBox(width: Espaco.s2),
                Chunk(
                  matiz: Matizes.navy,
                  raio: Raios.md,
                  lip: Lip.sm,
                  padding: const EdgeInsets.all(Espaco.s2),
                  habilitado: !combateEmAndamento,
                  semantica: 'Abrir mochila',
                  onTap: !combateEmAndamento ? aoAbrir : null,
                  child: const Icone(NomeIcone.mochila, tamanho: 24),
                ),
              ],
            ],
          ),
          const SizedBox(height: Espaco.s2),
          Wrap(
            spacing: Espaco.s2,
            runSpacing: Espaco.s1,
            children: [
              Selo('ATQ ${heroi.atqEfetivo}', matiz: Matizes.sky),
              Selo('DEF ${heroi.defEfetiva}', matiz: Matizes.navy),
              Selo('Poções ${heroi.pocoes}', matiz: Matizes.green),
            ],
          ),
        ],
      ),
    );
  }
}
