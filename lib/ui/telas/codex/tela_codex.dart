import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/mochila/folha_mochila.dart';
import 'package:material_ui/material_ui.dart';

/// Tela do Codex exibindo os itens lendários descobertos e vagas restantes.
class TelaCodex extends ConsumerWidget {
  /// Cria a tela do Codex ligada ao [metaProvider].
  const TelaCodex({super.key});

  static NomeIcone _resolverIcone(String nomeIcone) {
    for (final valor in NomeIcone.values) {
      if (valor.name == nomeIcone) {
        return valor;
      }
    }
    return NomeIcone.codex;
  }

  static String _rotuloSlotPorIcone(String icone) => switch (icone) {
    'espada' || 'machado' || 'cajado' || 'adaga' => 'Arma',
    'armadura' || 'escudo' || 'capa' || 'chapeu' => 'Armadura',
    'anel' || 'colar' || 'amuleto' || 'meia' => 'Amuleto',
    _ => 'Relíquia',
  };

  static String _rotuloDataDescoberta(String dataIso) {
    final limpa = dataIso.trim();
    if (limpa.isEmpty) {
      return 'Descoberto';
    }
    final data = DateTime.tryParse(limpa);
    if (data != null) {
      final dia = data.day.toString().padLeft(2, '0');
      final mes = data.month.toString().padLeft(2, '0');
      return '$dia/$mes/${data.year}';
    }
    return 'Descoberto';
  }

  void _abrirDetalhes(BuildContext context, EntradaCodex entrada) {
    showDialog<void>(
      context: context,
      barrierColor: Papel.scrim,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Papel.paper.withValues(alpha: 0),
          insetPadding: const EdgeInsets.all(Espaco.s4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ItemCard(
                  nome: entrada.nome,
                  raridade: Raridade.lendario,
                  slot: _rotuloSlotPorIcone(entrada.icone),
                  bonus: _rotuloDataDescoberta(entrada.dataIso),
                  efeito: rotuloEfeitoItem(entrada.efeito),
                  descricao: entrada.descricao,
                  icone: _resolverIcone(entrada.icone),
                ),
                const SizedBox(height: Espaco.s3),
                Chunk(
                  matiz: Matizes.navy,
                  semantica: 'Fechar',
                  onTap: () => Navigator.of(dialogContext).pop(),
                  child: TextoContornado(
                    'Fechar',
                    contorno: Matizes.navy.edge,
                    tamanho: 16,
                    alinhamento: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final codex = ref.watch(metaProvider.select((m) => m.codex));
    final totalVagas = math.max(Regras.vagasCodex, codex.length);
    final podeVoltar = Navigator.of(context).canPop();

    return Scaffold(
      body: FundoMasmorra(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Espaco.s4,
                  Espaco.s4,
                  Espaco.s4,
                  Espaco.s3,
                ),
                child: Row(
                  children: [
                    if (podeVoltar) ...[
                      Chunk(
                        matiz: Matizes.navy,
                        semantica: 'Voltar',
                        onTap: () => voltar(context),
                        child: TextoContornado(
                          'Voltar',
                          contorno: Matizes.navy.edge,
                          tamanho: 15,
                        ),
                      ),
                      const SizedBox(width: Espaco.s3),
                    ],
                    Expanded(
                      child: TextoContornado(
                        'Codex',
                        contorno: Matizes.gold.edge,
                        tamanho: 26,
                        maxLinhas: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: Espaco.s2),
                    Selo('${codex.length}/$totalVagas', matiz: Matizes.gold),
                  ],
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    Espaco.s4,
                    Espaco.s2,
                    Espaco.s4,
                    Espaco.s4,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: Espaco.s3,
                    mainAxisSpacing: Espaco.s3,
                    mainAxisExtent: 176,
                  ),
                  itemCount: totalVagas,
                  itemBuilder: (context, indice) {
                    if (indice < codex.length) {
                      final entrada = codex[indice];
                      return _CartaoCodexDescoberto(
                        entrada: entrada,
                        icone: _resolverIcone(entrada.icone),
                        onTap: () => _abrirDetalhes(context, entrada),
                      );
                    }
                    return _CartaoCodexVazio(numeroVaga: indice + 1);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartaoCodexDescoberto extends StatelessWidget {
  const _CartaoCodexDescoberto({
    required this.entrada,
    required this.icone,
    required this.onTap,
  });

  final EntradaCodex entrada;
  final NomeIcone icone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fundo = Color.lerp(Papel.paper, Raridades.lendario.glow, 0.2)!;
    return Semantics(
      container: true,
      button: true,
      label: '${entrada.nome}, Lendário',
      excludeSemantics: true,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: Espaco.toqueMin,
          minHeight: Espaco.toqueMin,
        ),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fundo,
              borderRadius: BorderRadius.circular(Raios.lg),
              border: Border.all(
                color: Raridades.lendario.edge,
                width: Contornos.md,
              ),
              boxShadow: [
                BoxShadow(
                  color: Raridades.lendario.edge,
                  offset: const Offset(0, Lip.sm),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(Espaco.s3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icone(icone, tamanho: 40),
                  const SizedBox(height: Espaco.s2),
                  Flexible(
                    child: Text(
                      entrada.nome,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: Fontes.display,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: CoresJogo.tinta,
                        height: 1.15,
                      ),
                    ),
                  ),
                  const SizedBox(height: Espaco.s2),
                  const Selo('Lendário', matiz: Matizes.gold),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CartaoCodexVazio extends StatelessWidget {
  const _CartaoCodexVazio({required this.numeroVaga});

  final int numeroVaga;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Vaga $numeroVaga: ainda não encontrado',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Matizes.navy.shade,
          borderRadius: BorderRadius.circular(Raios.lg),
          border: Border.all(color: Matizes.navy.edge, width: Contornos.md),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Espaco.s3),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextoContornado('?', contorno: Matizes.navy.edge, tamanho: 32),
              const SizedBox(height: Espaco.s2),
              TextoContornado(
                'Ainda não encontrado',
                contorno: Matizes.navy.edge,
                tamanho: 13,
                alinhamento: TextAlign.center,
                maxLinhas: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
