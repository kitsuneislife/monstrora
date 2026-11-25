import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/ui/kit/barra_topo.dart';
import 'package:masmorra_viva/ui/telas/mochila/folha_mochila.dart';
import 'package:material_ui/material_ui.dart';

/// [BarraTopo] ligada ao [partidaProvider] e ao [metaProvider].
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
    final aoAbrir = aoAbrirMochila ?? () => mostrarFolhaMochila(context);

    return BarraTopo(
      heroi: partida.heroi,
      ouro: meta.ouro,
      chaveMoeda: chaveMoeda,
      aoAbrirMochila: mostrarMochila ? aoAbrir : null,
      mochilaHabilitada: !combateEmAndamento,
      reduzirMovimento: reduzirMovimento(context, ref: ref),
    );
  }
}
