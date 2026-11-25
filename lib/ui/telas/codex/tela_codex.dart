import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/colecao.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/selo_elemento.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/mochila/folha_mochila.dart';
import 'package:material_ui/material_ui.dart';

enum _AbaCodex { criaturas, itens }

enum _EstadoCriatura { naoVista, vista, domada }

const List<double> _matrizCinza = <double>[
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
];

/// Tela do Codex e Bestiário exibindo criaturas vistas/domadas e itens lendários.
class TelaCodex extends ConsumerStatefulWidget {
  /// Cria a tela do Codex ligada ao [metaProvider].
  const TelaCodex({super.key});

  @override
  ConsumerState<TelaCodex> createState() => _TelaCodexState();
}

class _TelaCodexState extends ConsumerState<TelaCodex> {
  _AbaCodex _aba = _AbaCodex.criaturas;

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

  void _abrirDetalhesItem(BuildContext context, EntradaCodex entrada) {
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

  void _abrirDetalhesCriatura(
    BuildContext context,
    EntradaBestiario entrada,
    _EstadoCriatura estado,
    bool semAnimacao,
  ) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        barrierColor: Papel.scrim,
        backgroundColor: Papel.paper.withValues(alpha: 0),
        builder: (sheetContext) {
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(Espaco.s4),
              child: Painel(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (estado == _EstadoCriatura.naoVista) ...[
                      Center(
                        child: ColorFiltered(
                          colorFilter: const ColorFilter.mode(
                            Papel.tinta3,
                            BlendMode.srcIn,
                          ),
                          child: MonstroMontado(
                            aparencia: entrada.monstro.aparencia,
                            tamanho: 84,
                            reduzirMovimento: semAnimacao,
                          ),
                        ),
                      ),
                      const SizedBox(height: Espaco.s3),
                      const Text(
                        'Ainda não encontrado',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: Fontes.display,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: CoresJogo.tinta,
                        ),
                      ),
                    ] else ...[
                      Center(
                        child: _aplicarFiltroCriatura(
                          estado: estado,
                          child: MonstroMontado(
                            aparencia: entrada.monstro.aparencia,
                            tamanho: 96,
                            reduzirMovimento: semAnimacao,
                          ),
                        ),
                      ),
                      const SizedBox(height: Espaco.s3),
                      Text(
                        entrada.monstro.nome,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: Fontes.display,
                          fontWeight: FontWeight.w700,
                          fontSize: 20,
                          color: CoresJogo.tinta,
                        ),
                      ),
                      const SizedBox(height: Espaco.s2),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: Espaco.s2,
                        runSpacing: Espaco.s2,
                        children: [
                          SeloElemento(entrada.monstro.elemento),
                          if (entrada.ehChefe)
                            const Selo('Chefe', matiz: Matizes.red)
                          else if (estado == _EstadoCriatura.domada)
                            const Selo('Domado', matiz: Matizes.green)
                          else
                            const Selo('Visto', matiz: Matizes.cloud),
                        ],
                      ),
                      const SizedBox(height: Espaco.s3),
                      Text(
                        entrada.monstro.descricao,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: Fontes.texto,
                          fontSize: 15,
                          height: 1.4,
                          color: CoresJogo.tinta,
                        ),
                      ),
                      const SizedBox(height: Espaco.s2),
                      Text(
                        'Personalidade: ${entrada.monstro.personalidade}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: Fontes.texto,
                          fontSize: 13,
                          color: Papel.tinta2,
                        ),
                      ),
                    ],
                    const SizedBox(height: Espaco.s4),
                    Chunk(
                      matiz: Matizes.navy,
                      semantica: 'Fechar',
                      onTap: () => Navigator.of(sheetContext).pop(),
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
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meta = ref.watch(metaProvider);
    final fonteLocal = ref.watch(fonteLocalProvider);
    final semAnimacao = reduzirMovimento(context, ref: ref);
    final catalogo = montarCatalogoBestiario(
      monstros: fonteLocal.catalogoMonstros,
      chefes: fonteLocal.catalogoChefes,
    );
    final domaveis = catalogo.where((e) => !e.ehChefe).toList();
    final domadasContadas = domaveis
        .where((e) => meta.especiesDomadas.contains(e.monstro.nome))
        .length;
    final totalDomaveis = domaveis.length;
    final totalVagas = math.max(Regras.vagasCodex, meta.codex.length);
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
                  Espaco.s2,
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
                        'Bestiário',
                        contorno: Matizes.gold.edge,
                        tamanho: 26,
                        maxLinhas: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: Espaco.s2),
                    if (_aba == _AbaCodex.itens)
                      Selo(
                        '${meta.codex.length}/$totalVagas',
                        matiz: Matizes.gold,
                      )
                    else
                      Selo(
                        '$domadasContadas/$totalDomaveis',
                        matiz: Matizes.gold,
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Espaco.s4),
                child: Row(
                  children: [
                    Expanded(
                      child: Chunk(
                        matiz: _aba == _AbaCodex.criaturas
                            ? Matizes.gold
                            : Matizes.navy,
                        semantica: 'Criaturas',
                        onTap: () => setState(() => _aba = _AbaCodex.criaturas),
                        child: TextoContornado(
                          'Criaturas',
                          contorno:
                              (_aba == _AbaCodex.criaturas
                                      ? Matizes.gold
                                      : Matizes.navy)
                                  .edge,
                          tamanho: 15,
                          alinhamento: TextAlign.center,
                        ),
                      ),
                    ),
                    const SizedBox(width: Espaco.s2),
                    Expanded(
                      child: Chunk(
                        matiz: _aba == _AbaCodex.itens
                            ? Matizes.gold
                            : Matizes.navy,
                        semantica: 'Itens',
                        onTap: () => setState(() => _aba = _AbaCodex.itens),
                        child: TextoContornado(
                          'Itens',
                          contorno:
                              (_aba == _AbaCodex.itens
                                      ? Matizes.gold
                                      : Matizes.navy)
                                  .edge,
                          tamanho: 15,
                          alinhamento: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Espaco.s3),
              Expanded(
                child: _aba == _AbaCodex.criaturas
                    ? _construirAbaCriaturas(
                        context: context,
                        meta: meta,
                        catalogo: catalogo,
                        domadasContadas: domadasContadas,
                        totalDomaveis: totalDomaveis,
                        semAnimacao: semAnimacao,
                      )
                    : _construirAbaItens(
                        context: context,
                        codex: meta.codex,
                        totalVagas: totalVagas,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _construirAbaCriaturas({
    required BuildContext context,
    required Meta meta,
    required List<EntradaBestiario> catalogo,
    required int domadasContadas,
    required int totalDomaveis,
    required bool semAnimacao,
  }) {
    final marco = proximoMarco(domadasContadas);
    final fracaoMarco = marco == null
        ? 1.0
        : (domadasContadas / marco.domadas).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Espaco.s4),
          child: Painel(
            padding: const EdgeInsets.all(Espaco.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Domadas $domadasContadas de $totalDomaveis',
                  style: const TextStyle(
                    fontFamily: Fontes.display,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: CoresJogo.tinta,
                  ),
                ),
                const SizedBox(height: Espaco.s1),
                Text(
                  marco == null
                      ? 'Todos os marcos de coleção alcançados'
                      : 'Próximo marco: ${marco.domadas} domadas, +${marco.ouro} de ouro',
                  style: const TextStyle(
                    fontFamily: Fontes.texto,
                    fontSize: 13,
                    color: Papel.tinta2,
                  ),
                ),
                const SizedBox(height: Espaco.s2),
                ClipRRect(
                  borderRadius: BorderRadius.circular(Raios.pill),
                  child: Container(
                    height: 8,
                    color: Papel.paper3,
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: fracaoMarco,
                      child: Container(color: Matizes.gold.base),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Espaco.s3),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(
              Espaco.s4,
              Espaco.s1,
              Espaco.s4,
              Espaco.s4,
            ),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: Espaco.s2,
              mainAxisSpacing: Espaco.s2,
              mainAxisExtent: 176,
            ),
            itemCount: catalogo.length,
            itemBuilder: (context, indice) {
              final entrada = catalogo[indice];
              final nome = entrada.monstro.nome;
              final domada =
                  !entrada.ehChefe && meta.especiesDomadas.contains(nome);
              final vista = domada || meta.especiesVistas.contains(nome);
              final estado = domada
                  ? _EstadoCriatura.domada
                  : (vista ? _EstadoCriatura.vista : _EstadoCriatura.naoVista);

              return _CartaoBestiario(
                entrada: entrada,
                estado: estado,
                semAnimacao: semAnimacao,
                onTap: () => _abrirDetalhesCriatura(
                  context,
                  entrada,
                  estado,
                  semAnimacao,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _construirAbaItens({
    required BuildContext context,
    required List<EntradaCodex> codex,
    required int totalVagas,
  }) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(
        Espaco.s4,
        Espaco.s1,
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
            onTap: () => _abrirDetalhesItem(context, entrada),
          );
        }
        return _CartaoCodexVazio(numeroVaga: indice + 1);
      },
    );
  }
}

Widget _aplicarFiltroCriatura({
  required _EstadoCriatura estado,
  required Widget child,
}) {
  return switch (estado) {
    _EstadoCriatura.naoVista => ColorFiltered(
      colorFilter: const ColorFilter.mode(Papel.tinta3, BlendMode.srcIn),
      child: child,
    ),
    _EstadoCriatura.vista => ColorFiltered(
      colorFilter: const ColorFilter.matrix(_matrizCinza),
      child: child,
    ),
    _EstadoCriatura.domada => child,
  };
}

class _CartaoBestiario extends StatelessWidget {
  const _CartaoBestiario({
    required this.entrada,
    required this.estado,
    required this.semAnimacao,
    required this.onTap,
  });

  final EntradaBestiario entrada;
  final _EstadoCriatura estado;
  final bool semAnimacao;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nomeExibido = estado == _EstadoCriatura.naoVista
        ? '???'
        : entrada.monstro.nome;
    final rotuloEstado = switch (estado) {
      _EstadoCriatura.naoVista => null,
      _EstadoCriatura.vista => 'Visto',
      _EstadoCriatura.domada => 'Domado',
    };
    final fundo = switch (estado) {
      _EstadoCriatura.naoVista => Papel.paper3,
      _EstadoCriatura.vista => Papel.paper2,
      _EstadoCriatura.domada => Papel.paper,
    };
    final borda = switch (estado) {
      _EstadoCriatura.naoVista => Papel.tinta3,
      _EstadoCriatura.vista => Matizes.cloud.edge,
      _EstadoCriatura.domada => Matizes.green.edge,
    };

    return Semantics(
      container: true,
      button: true,
      label: rotuloEstado == null ? nomeExibido : '$nomeExibido, $rotuloEstado',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fundo,
            borderRadius: BorderRadius.circular(Raios.lg),
            border: Border.all(color: borda, width: Contornos.md),
          ),
          child: Padding(
            padding: const EdgeInsets.all(Espaco.s2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _aplicarFiltroCriatura(
                  estado: estado,
                  child: MonstroMontado(
                    aparencia: entrada.monstro.aparencia,
                    tamanho: 56,
                    reduzirMovimento: semAnimacao,
                  ),
                ),
                const SizedBox(height: Espaco.s1),
                Flexible(
                  child: Text(
                    nomeExibido,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: Fontes.display,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: CoresJogo.tinta,
                      height: 1.15,
                    ),
                  ),
                ),
                if (estado == _EstadoCriatura.domada) ...[
                  const SizedBox(height: Espaco.s1),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SeloElemento(entrada.monstro.elemento),
                  ),
                ],
                if (rotuloEstado != null) ...[
                  const SizedBox(height: Espaco.s1),
                  Text(
                    rotuloEstado,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: Fontes.texto,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: estado == _EstadoCriatura.domada
                          ? Matizes.green.edge
                          : Papel.tinta2,
                    ),
                  ),
                ],
              ],
            ),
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
