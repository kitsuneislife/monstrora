import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/kit/toast.dart';
import 'package:material_ui/material_ui.dart';

/// Rótulo em PT-BR correspondente a um [Slot] de equipamento.
String rotuloSlotItem(Slot slot) => switch (slot) {
  Slot.arma => 'Arma',
  Slot.armadura => 'Armadura',
  Slot.amuleto => 'Amuleto',
};

/// Texto formatado do bônus numérico concedido por [item].
String textoBonusItem(Item item) => switch (item.slot) {
  Slot.arma => '+${item.bonus} ATQ',
  Slot.armadura => '+${item.bonus} DEF',
  Slot.amuleto => '+${item.bonus * Regras.multiplicadorAmuleto} PV',
};

/// Rótulo em PT-BR de um [EfeitoItem], ou `null` para [EfeitoItem.nenhum].
String? rotuloEfeitoItem(EfeitoItem efeito) => switch (efeito) {
  EfeitoItem.queimar => 'Queima ao atacar',
  EfeitoItem.congelar => 'Congela ao atacar',
  EfeitoItem.rouboVida => 'Roubo de vida',
  EfeitoItem.espinhos => 'Espinhos',
  EfeitoItem.sorte => 'Sorte',
  EfeitoItem.segundaChance => 'Segunda chance',
  EfeitoItem.nenhum => null,
};

/// Resolve o [NomeIcone] do kit visual associado a [item] com fallback por slot.
NomeIcone iconeDoItem(Item item) {
  for (final valor in NomeIcone.values) {
    if (valor.name == item.icone) {
      return valor;
    }
  }
  return switch (item.slot) {
    Slot.arma => NomeIcone.espada,
    Slot.armadura => NomeIcone.armadura,
    Slot.amuleto => NomeIcone.amuleto,
  };
}

/// Abre a folha modal da mochila e equipamento ligada ao [partidaProvider].
Future<void> mostrarFolhaMochila(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    barrierColor: Papel.scrim,
    backgroundColor: Papel.paper.withValues(alpha: 0),
    builder: (_) => const FolhaMochila(),
  );
}

/// Folha exibindo os 3 slots equipados e os itens guardados na mochila.
class FolhaMochila extends ConsumerStatefulWidget {
  /// Cria a folha de mochila e equipamento.
  const FolhaMochila({super.key});

  @override
  ConsumerState<FolhaMochila> createState() => _FolhaMochilaState();
}

class _FolhaMochilaState extends ConsumerState<FolhaMochila> {
  int? _indiceSelecionado;

  void _equiparSelecionado(Item item) {
    final resultado = ref.read(partidaProvider.notifier).equipar(item);
    setState(() {
      _indiceSelecionado = null;
    });
    if (resultado.aviso != null) {
      mostrarToast(context, resultado.aviso!, matiz: Matizes.orange);
    }
  }

  @override
  Widget build(BuildContext context) {
    final partida = ref.watch(partidaProvider);
    if (partida == null) {
      return const SizedBox.shrink();
    }

    final heroi = partida.heroi;
    final mochila = heroi.mochila;
    final indiceValido =
        _indiceSelecionado != null && _indiceSelecionado! < mochila.length
        ? _indiceSelecionado
        : null;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(Espaco.s4),
        child: SingleChildScrollView(
          child: Painel(
            titulo: 'Mochila',
            matizTitulo: Matizes.navy,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: Espaco.s2,
                  runSpacing: Espaco.s1,
                  children: [
                    Selo('PV ${heroi.pv}/${heroi.pvMax}', matiz: Matizes.green),
                    Selo('ATQ ${heroi.atqEfetivo}', matiz: Matizes.sky),
                    Selo('DEF ${heroi.defEfetiva}', matiz: Matizes.navy),
                  ],
                ),
                const SizedBox(height: Espaco.s3),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.5,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Equipados',
                          style: TextStyle(
                            fontFamily: Fontes.display,
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                            color: CoresJogo.tinta,
                          ),
                        ),
                        const SizedBox(height: Espaco.s2),
                        _SlotEquipado(
                          slot: Slot.arma,
                          item: heroi.equipamento.arma,
                        ),
                        const SizedBox(height: Espaco.s2),
                        _SlotEquipado(
                          slot: Slot.armadura,
                          item: heroi.equipamento.armadura,
                        ),
                        const SizedBox(height: Espaco.s2),
                        _SlotEquipado(
                          slot: Slot.amuleto,
                          item: heroi.equipamento.amuleto,
                        ),
                        const SizedBox(height: Espaco.s4),
                        Text(
                          'Mochila (${mochila.length}/${Regras.maxMochila})',
                          style: const TextStyle(
                            fontFamily: Fontes.display,
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                            color: CoresJogo.tinta,
                          ),
                        ),
                        const SizedBox(height: Espaco.s2),
                        if (mochila.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: Espaco.s2),
                            child: Text(
                              'Nenhum item guardado na mochila.',
                              style: TextStyle(
                                fontSize: 14,
                                color: Papel.tinta2,
                              ),
                            ),
                          )
                        else
                          for (var i = 0; i < mochila.length; i++) ...[
                            if (i > 0) const SizedBox(height: Espaco.s2),
                            ItemCard(
                              nome: mochila[i].nome,
                              raridade: mochila[i].raridade,
                              slot: rotuloSlotItem(mochila[i].slot),
                              bonus: textoBonusItem(mochila[i]),
                              efeito: rotuloEfeitoItem(
                                mochila[i].efeitoEspecial,
                              ),
                              descricao: mochila[i].descricao,
                              icone: iconeDoItem(mochila[i]),
                              compacto: true,
                              selecionado: indiceValido == i,
                              onTap: () {
                                setState(() {
                                  _indiceSelecionado = indiceValido == i
                                      ? null
                                      : i;
                                });
                              },
                            ),
                          ],
                      ],
                    ),
                  ),
                ),
                if (indiceValido != null) ...[
                  const SizedBox(height: Espaco.s4),
                  Chunk(
                    matiz: Matizes.green,
                    semantica: 'Equipar',
                    onTap: () => _equiparSelecionado(mochila[indiceValido]),
                    child: TextoContornado(
                      'Equipar',
                      contorno: Matizes.green.edge,
                      tamanho: 16,
                      alinhamento: TextAlign.center,
                    ),
                  ),
                ],
                const SizedBox(height: Espaco.s3),
                Chunk(
                  matiz: Matizes.cloud,
                  semantica: 'Fechar mochila',
                  onTap: () => Navigator.of(context).pop(),
                  child: TextoContornado(
                    'Fechar',
                    contorno: Matizes.cloud.edge,
                    tamanho: 16,
                    alinhamento: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlotEquipado extends StatelessWidget {
  const _SlotEquipado({required this.slot, required this.item});

  final Slot slot;
  final Item? item;

  @override
  Widget build(BuildContext context) {
    final equipado = item;
    if (equipado != null) {
      return ItemCard(
        nome: equipado.nome,
        raridade: equipado.raridade,
        slot: rotuloSlotItem(equipado.slot),
        bonus: textoBonusItem(equipado),
        efeito: rotuloEfeitoItem(equipado.efeitoEspecial),
        descricao: equipado.descricao,
        icone: iconeDoItem(equipado),
        compacto: true,
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Espaco.s3,
        vertical: Espaco.s2,
      ),
      decoration: BoxDecoration(
        color: Papel.paper2,
        borderRadius: BorderRadius.circular(Raios.md),
        border: Border.all(color: Papel.paper4, width: Contornos.sm),
      ),
      child: Text(
        '${rotuloSlotItem(slot)} — vazio',
        style: const TextStyle(
          fontFamily: Fontes.texto,
          fontSize: 14,
          color: Papel.tinta2,
        ),
      ),
    );
  }
}
