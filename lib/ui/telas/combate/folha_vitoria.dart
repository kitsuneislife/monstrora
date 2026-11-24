import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/ui/jogo/revelacao_item.dart';
import 'package:masmorra_viva/ui/jogo/texto_maquina.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/kit/toast.dart';
import 'package:masmorra_viva/ui/telas/mochila/folha_mochila.dart';
import 'package:material_ui/material_ui.dart';

enum _EstadoLoot { fechado, abrindo, aberto }

/// Abre a folha modal de vitória ao derrotar um monstro ou o chefe.
Future<void> mostrarFolhaVitoria(
  BuildContext context, {
  required String falaDerrota,
  required int ouroGanho,
  required bool ehChefe,
  required bool reduzirMovimento,
  ItemSorteado? loot,
  GanhoXp? ganhoXp,
  int marcoColecaoOuro = 0,
  required VoidCallback onContinuar,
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
        ganhoXp: ganhoXp,
        marcoColecaoOuro: marcoColecaoOuro,
        onContinuar: onContinuar,
      );
    },
  );
}

/// Folha de vitória com fala de derrota do inimigo, ouro ganho e eventual loot.
class FolhaVitoria extends ConsumerStatefulWidget {
  /// Cria a folha de vitória de combate.
  const FolhaVitoria({
    super.key,
    required this.falaDerrota,
    required this.ouroGanho,
    required this.ehChefe,
    required this.reduzirMovimento,
    this.loot,
    this.ganhoXp,
    this.marcoColecaoOuro = 0,
    required this.onContinuar,
  });

  /// Fala final do monstro ou chefe derrotado.
  final String falaDerrota;

  /// Ouro recebido pela vitória no combate.
  final int ouroGanho;

  /// Indica se o inimigo vencido era o chefe final.
  final bool ehChefe;

  /// Desativa a animação letra a letra e efeitos quando verdadeiro.
  final bool reduzirMovimento;

  /// Item sorteado como espólio, quando houver.
  final ItemSorteado? loot;

  /// Progresso de XP, subida de nível e evolução da criatura ativa.
  final GanhoXp? ganhoXp;

  /// Ouro extra concedido por marco de coleção alcançado neste combate.
  final int marcoColecaoOuro;

  /// Ação acionada ao concluir a folha (fechar e avançar).
  final VoidCallback onContinuar;

  @override
  ConsumerState<FolhaVitoria> createState() => _FolhaVitoriaState();
}

class _FolhaVitoriaState extends ConsumerState<FolhaVitoria>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tremidaController;
  late final Animation<double> _deslocamentoX;

  _EstadoLoot _estado = _EstadoLoot.fechado;
  Item? _itemRevelado;
  bool _revelacaoConcluida = false;
  bool _concluido = false;

  @override
  void initState() {
    super.initState();
    _tremidaController = AnimationController(
      vsync: this,
      duration: Tempos.tremidaCritico,
    );
    _deslocamentoX = Tween<double>(begin: -6.0, end: 6.0).animate(
      CurvedAnimation(parent: _tremidaController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sincronizarTremida();
  }

  void _sincronizarTremida({bool? desativarAnimacao}) {
    final reduzir =
        desativarAnimacao ??
        (widget.reduzirMovimento || reduzirMovimento(context, ref: ref));
    final deveTremer = _estado == _EstadoLoot.abrindo && !reduzir;
    if (deveTremer) {
      if (!_tremidaController.isAnimating) {
        _tremidaController.repeat(reverse: true);
      }
    } else {
      _tremidaController.stop();
      _tremidaController.value = 0.5;
    }
  }

  @override
  void dispose() {
    _tremidaController.dispose();
    super.dispose();
  }

  Future<void> _abrirBau() async {
    final loot = widget.loot;
    if (_estado != _EstadoLoot.fechado || loot == null) {
      return;
    }

    setState(() {
      _estado = _EstadoLoot.abrindo;
    });
    _sincronizarTremida();

    final item = await ref
        .read(partidaProvider.notifier)
        .abrirBau(itemSorteado: loot);
    if (!mounted) {
      return;
    }

    setState(() {
      _itemRevelado = item;
      _estado = _EstadoLoot.aberto;
      _revelacaoConcluida = false;
    });
    _sincronizarTremida();
  }

  void _finalizar({required bool equipar}) {
    final item = _itemRevelado;
    if (_concluido || item == null) {
      return;
    }
    _concluido = true;

    final controlador = ref.read(partidaProvider.notifier);
    final resultado = equipar
        ? controlador.equipar(item)
        : controlador.guardar(item);

    if (resultado.aviso != null) {
      mostrarToast(context, resultado.aviso!, matiz: Matizes.orange);
    }
    controlador.resolverSala();
    widget.onContinuar();
  }

  @override
  Widget build(BuildContext context) {
    final temLoot = !widget.ehChefe && widget.loot != null;
    final desativarAnimacao =
        widget.reduzirMovimento || reduzirMovimento(context, ref: ref);
    _sincronizarTremida(desativarAnimacao: desativarAnimacao);

    return PopScope(
      canPop: false,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(Espaco.s4),
          child: SingleChildScrollView(
            child: Painel(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Vitória',
                      style: TextStyle(
                        fontFamily: Fontes.display,
                        fontWeight: FontWeight.w700,
                        fontSize: 22,
                        color: Matizes.gold.edge,
                      ),
                    ),
                  ),
                  const SizedBox(height: Espaco.s3),
                  TextoMaquina(
                    widget.falaDerrota,
                    intervaloPorLetra: desativarAnimacao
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
                        '+${widget.ouroGanho} de ouro',
                        matiz: Matizes.gold,
                        icone: const Icone(NomeIcone.ouro, tamanho: 16),
                      ),
                      if (temLoot)
                        const Selo(
                          'Item encontrado',
                          matiz: Matizes.orange,
                          icone: Icone(NomeIcone.bau, tamanho: 16),
                        ),
                      if (widget.ganhoXp case final xp? when xp.subiuDeNivel)
                        Selo(
                          'Subiu para o nível ${xp.nivelDepois}',
                          matiz: Matizes.green,
                        ),
                      if (widget.ganhoXp case final xp? when xp.evoluiu)
                        const Selo('Evoluiu!', matiz: Matizes.orange),
                    ],
                  ),
                  if (widget.marcoColecaoOuro > 0) ...[
                    const SizedBox(height: Espaco.s2),
                    Text(
                      'Marco de coleção: +${widget.marcoColecaoOuro} de ouro',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: Fontes.display,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Matizes.gold.edge,
                      ),
                    ),
                  ],
                  if (widget.ganhoXp case final ganho?) ...[
                    const SizedBox(height: Espaco.s3),
                    _BarraXpVitoria(
                      ganho: ganho,
                      desativarAnimacao: desativarAnimacao,
                    ),
                  ],
                  const SizedBox(height: Espaco.s4),
                  if (temLoot)
                    _construirSecaoLoot(desativarAnimacao)
                  else
                    Chunk(
                      matiz: Matizes.gold,
                      lip: Lip.lg,
                      semantica: 'Continuar',
                      onTap: widget.onContinuar,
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

  Widget _construirSecaoLoot(bool desativarAnimacao) {
    return switch (_estado) {
      _EstadoLoot.fechado => Chunk(
        matiz: Matizes.orange,
        lip: Lip.lg,
        semantica: 'Abrir baú',
        padding: const EdgeInsets.symmetric(
          horizontal: Espaco.s5,
          vertical: Espaco.s4,
        ),
        onTap: () => unawaited(_abrirBau()),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icone(NomeIcone.bau, tamanho: 56),
            const SizedBox(height: Espaco.s2),
            TextoContornado(
              'Abrir baú',
              contorno: Matizes.orange.edge,
              tamanho: 18,
              alinhamento: TextAlign.center,
            ),
          ],
        ),
      ),
      _EstadoLoot.abrindo => AnimatedBuilder(
        animation: _tremidaController,
        builder: (context, child) {
          final dx = desativarAnimacao ? 0.0 : _deslocamentoX.value;
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: Chunk(
          matiz: Matizes.orange,
          lip: Lip.lg,
          semantica: 'Abrindo o baú',
          padding: const EdgeInsets.symmetric(
            horizontal: Espaco.s5,
            vertical: Espaco.s4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icone(NomeIcone.bau, tamanho: 56),
              const SizedBox(height: Espaco.s2),
              TextoContornado(
                'Abrindo o baú…',
                contorno: Matizes.orange.edge,
                tamanho: 18,
                alinhamento: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
      _EstadoLoot.aberto => _construirItemRevelado(desativarAnimacao),
    };
  }

  Widget _construirItemRevelado(bool desativarAnimacao) {
    final item = _itemRevelado;
    if (item == null) {
      return const SizedBox.shrink();
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RevelacaoItem(
          key: ValueKey('${item.id}-${item.raridade.name}'),
          raridade: item.raridade,
          reduzirMovimento: desativarAnimacao,
          aoConcluir: () {
            if (!mounted || _revelacaoConcluida) {
              return;
            }
            setState(() {
              _revelacaoConcluida = true;
            });
          },
          filho: ItemCard(
            nome: item.nome,
            raridade: item.raridade,
            slot: rotuloSlotItem(item.slot),
            bonus: textoBonusItem(item),
            efeito: rotuloEfeitoItem(item.efeitoEspecial),
            descricao: item.descricao,
            icone: iconeDoItem(item),
          ),
        ),
        if (_revelacaoConcluida) ...[
          const SizedBox(height: Espaco.s4),
          Row(
            children: [
              Expanded(
                child: Chunk(
                  matiz: Matizes.green,
                  semantica: 'Equipar',
                  onTap: () => _finalizar(equipar: true),
                  child: TextoContornado(
                    'Equipar',
                    contorno: Matizes.green.edge,
                    tamanho: 18,
                    alinhamento: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(width: Espaco.s3),
              Expanded(
                child: Chunk(
                  matiz: Matizes.cloud,
                  semantica: 'Guardar',
                  onTap: () => _finalizar(equipar: false),
                  child: TextoContornado(
                    'Guardar',
                    contorno: Matizes.cloud.edge,
                    tamanho: 18,
                    alinhamento: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _BarraXpVitoria extends StatelessWidget {
  const _BarraXpVitoria({required this.ganho, required this.desativarAnimacao});

  final GanhoXp ganho;
  final bool desativarAnimacao;

  @override
  Widget build(BuildContext context) {
    final fracaoAntes = ganho.xpMaxAntes > 0
        ? (ganho.xpAntes / ganho.xpMaxAntes).clamp(0.0, 1.0)
        : 0.0;
    final fracaoDepois = ganho.xpMaxDepois > 0
        ? (ganho.xpDepois / ganho.xpMaxDepois).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Nível ${ganho.nivelDepois}',
              style: const TextStyle(
                fontFamily: Fontes.display,
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: CoresJogo.tinta,
              ),
            ),
            Text(
              'XP ${ganho.xpDepois}/${ganho.xpMaxDepois}',
              style: const TextStyle(
                fontFamily: Fontes.texto,
                fontSize: 12,
                color: Papel.tinta2,
              ),
            ),
          ],
        ),
        const SizedBox(height: Espaco.s1),
        ClipRRect(
          borderRadius: BorderRadius.circular(Raios.sm),
          child: Container(
            height: 10,
            color: Papel.paper3,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: fracaoAntes, end: fracaoDepois),
              duration: desativarAnimacao ? Duration.zero : Tempos.barraValor,
              curve: Curves.easeOut,
              builder: (context, valor, _) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: valor.clamp(0.0, 1.0),
                    child: Container(color: Matizes.green.edge),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
