import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/ui/jogo/texto_maquina.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

/// Abre a folha modal de vitória ao derrotar um monstro ou o chefe.
Future<void> mostrarFolhaVitoria(
  BuildContext context, {
  required String falaDerrota,
  required int ouroGanho,
  required bool ehChefe,
  required bool reduzirMovimento,
  ItemSorteado? loot,
  required VoidCallback onContinuar,
  VoidCallback? onAbrirBau,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    isScrollControlled: true,
    barrierColor: Papel.scrim,
    backgroundColor: Papel.paper.withValues(alpha: 0),
    builder: (sheetContext) {
      return FolhaVitoria(
        falaDerrota: falaDerrota,
        ouroGanho: ouroGanho,
        ehChefe: ehChefe,
        reduzirMovimento: reduzirMovimento,
        loot: loot,
        onContinuar: onContinuar,
        onAbrirBau: onAbrirBau,
      );
    },
  );
}

/// Folha de vitória com fala de derrota do inimigo, ouro ganho e eventual loot.
class FolhaVitoria extends StatelessWidget {
  /// Cria a folha de vitória de combate.
  const FolhaVitoria({
    super.key,
    required this.falaDerrota,
    required this.ouroGanho,
    required this.ehChefe,
    required this.reduzirMovimento,
    this.loot,
    required this.onContinuar,
    this.onAbrirBau,
  });

  /// Fala final do monstro ou chefe derrotado.
  final String falaDerrota;

  /// Ouro recebido pela vitória no combate.
  final int ouroGanho;

  /// Indica se o inimigo vencido era o chefe final.
  final bool ehChefe;

  /// Desativa a animação letra a letra quando verdadeiro.
  final bool reduzirMovimento;

  /// Item sorteado como espólio, quando houver.
  final ItemSorteado? loot;

  /// Ação acionada ao tocar em **Continuar**.
  final VoidCallback onContinuar;

  /// Ação acionada ao tocar em **Abrir baú** quando há [loot].
  final VoidCallback? onAbrirBau;

  @override
  Widget build(BuildContext context) {
    final temLoot = !ehChefe && loot != null && onAbrirBau != null;

    return PopScope(
      canPop: false,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(Espaco.s4),
          child: SingleChildScrollView(
            child: Painel(
              titulo: 'Vitória',
              matizTitulo: Matizes.gold,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextoMaquina(
                    falaDerrota,
                    intervaloPorLetra: reduzirMovimento
                        ? Duration.zero
                        : Tempos.letra,
                    estilo: const TextStyle(
                      fontFamily: Fontes.texto,
                      fontSize: 16,
                      height: 1.4,
                      color: CoresJogo.tinta,
                    ),
                  ),
                  const SizedBox(height: Espaco.s4),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: Espaco.s2,
                    runSpacing: Espaco.s2,
                    children: [
                      Selo(
                        '+$ouroGanho de ouro',
                        matiz: Matizes.gold,
                        icone: const Icone(NomeIcone.ouro, tamanho: 16),
                      ),
                      if (temLoot)
                        const Selo(
                          'Item encontrado',
                          matiz: Matizes.orange,
                          icone: Icone(NomeIcone.bau, tamanho: 16),
                        ),
                    ],
                  ),
                  const SizedBox(height: Espaco.s4),
                  if (temLoot)
                    Chunk(
                      matiz: Matizes.orange,
                      lip: Lip.lg,
                      semantica: 'Abrir baú',
                      onTap: onAbrirBau,
                      child: TextoContornado(
                        'Abrir baú',
                        contorno: Matizes.orange.edge,
                        tamanho: 18,
                        alinhamento: TextAlign.center,
                      ),
                    )
                  else
                    Chunk(
                      matiz: Matizes.gold,
                      lip: Lip.lg,
                      semantica: 'Continuar',
                      onTap: onContinuar,
                      child: TextoContornado(
                        'Continuar',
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
      ),
    );
  }
}
