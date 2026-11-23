import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/ui/jogo/hud.dart';
import 'package:masmorra_viva/ui/jogo/revelacao_item.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/kit/toast.dart';
import 'package:masmorra_viva/ui/telas/mochila/folha_mochila.dart';
import 'package:material_ui/material_ui.dart';

enum _EstadoBau { fechado, abrindo, aberto }

/// Tela de abertura de baú ou loot de combate com batismo e opção de equipar ou guardar.
class TelaBau extends ConsumerStatefulWidget {
  /// Cria a tela de baú, opcionalmente recebendo [itemSorteado] ou [itemPronto].
  const TelaBau({
    super.key,
    this.itemSorteado,
    this.itemPronto,
    this.resolverSalaAoSair = true,
  });

  /// Loot já sorteado (combate ou evento) que precisa ser batizado ao abrir.
  final ItemSorteado? itemSorteado;

  /// Item completo já batizado para revelação direta ao tocar.
  final Item? itemPronto;

  /// Marca a sala atual como resolvida ao concluir quando verdadeiro.
  final bool resolverSalaAoSair;

  @override
  ConsumerState<TelaBau> createState() => _TelaBauState();
}

class _TelaBauState extends ConsumerState<TelaBau>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tremidaController;
  late final Animation<double> _deslocamentoX;

  _EstadoBau _estado = _EstadoBau.fechado;
  Item? _itemRevelado;
  bool _animacoesDesabilitadas = false;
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
    _animacoesDesabilitadas =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _sincronizarTremida();
  }

  void _sincronizarTremida() {
    final reduzir = ref.read(configProvider).reduzirMovimento;
    final deveTremer =
        _estado == _EstadoBau.abrindo && !reduzir && !_animacoesDesabilitadas;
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
    if (_estado != _EstadoBau.fechado) {
      return;
    }

    final pronto = widget.itemPronto;
    if (pronto != null) {
      setState(() {
        _itemRevelado = pronto;
        _estado = _EstadoBau.aberto;
        _revelacaoConcluida = false;
      });
      _sincronizarTremida();
      return;
    }

    setState(() {
      _estado = _EstadoBau.abrindo;
    });
    _sincronizarTremida();

    final item = await ref
        .read(partidaProvider.notifier)
        .abrirBau(itemSorteado: widget.itemSorteado);
    if (!mounted) {
      return;
    }

    setState(() {
      _itemRevelado = item;
      _estado = _EstadoBau.aberto;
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
    if (widget.resolverSalaAoSair) {
      controlador.resolverSala();
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final partida = ref.watch(partidaProvider);
    final config = ref.watch(configProvider);
    final desativarAnimacao =
        config.reduzirMovimento || _animacoesDesabilitadas;

    if (partida == null) {
      return const Scaffold(body: FundoMasmorra());
    }

    final item = _itemRevelado;

    return ProtecaoSaidaPartida(
      aoConfirmarSaida: () => irParaTaverna(context, limparPilha: true),
      child: Scaffold(
        body: FundoMasmorra(
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const HudPartida(mostrarMochila: false),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Espaco.s4),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: switch (_estado) {
                          _EstadoBau.fechado => _construirFechado(),
                          _EstadoBau.abrindo => _construirAbrindo(
                            desativarAnimacao,
                          ),
                          _EstadoBau.aberto => _construirAberto(item!),
                        },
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

  Widget _construirFechado() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: Espaco.s6),
        TextoContornado(
          'Baú encontrado',
          contorno: Matizes.orange.edge,
          tamanho: 28,
          alinhamento: TextAlign.center,
        ),
        const SizedBox(height: Espaco.s2),
        const Text(
          'Toque no baú para abrir',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: Fontes.texto,
            fontSize: 16,
            color: CoresJogo.branco,
          ),
        ),
        const SizedBox(height: Espaco.s6),
        Chunk(
          matiz: Matizes.orange,
          raio: Raios.xl,
          lip: Lip.lg,
          semantica: 'Abrir baú',
          padding: const EdgeInsets.symmetric(
            horizontal: Espaco.s8,
            vertical: Espaco.s6,
          ),
          onTap: () => unawaited(_abrirBau()),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icone(NomeIcone.bau, tamanho: 96),
              const SizedBox(height: Espaco.s3),
              TextoContornado(
                'Abrir baú',
                contorno: Matizes.orange.edge,
                tamanho: 20,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _construirAbrindo(bool desativarAnimacao) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: Espaco.s8),
        AnimatedBuilder(
          animation: _tremidaController,
          builder: (context, child) {
            final dx = desativarAnimacao ? 0.0 : _deslocamentoX.value;
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: Chunk(
            matiz: Matizes.orange,
            raio: Raios.xl,
            lip: Lip.lg,
            semantica: 'Abrindo o baú',
            padding: const EdgeInsets.symmetric(
              horizontal: Espaco.s8,
              vertical: Espaco.s6,
            ),
            child: const Icone(NomeIcone.bau, tamanho: 96),
          ),
        ),
        const SizedBox(height: Espaco.s5),
        TextoContornado(
          'Abrindo o baú…',
          contorno: Matizes.orange.edge,
          tamanho: 22,
          alinhamento: TextAlign.center,
        ),
      ],
    );
  }

  Widget _construirAberto(Item item) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Espaco.s3),
        TextoContornado(
          'Item encontrado!',
          contorno: Matizes.gold.edge,
          tamanho: 26,
          alinhamento: TextAlign.center,
        ),
        const SizedBox(height: Espaco.s4),
        RevelacaoItem(
          key: ValueKey('${item.id}-${item.raridade.name}'),
          raridade: item.raridade,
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
          const SizedBox(height: Espaco.s5),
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
