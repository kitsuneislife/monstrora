import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/recursos.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/taverna.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/pilula_moeda.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/kit/toast.dart';
import 'package:material_ui/material_ui.dart';

/// Tela da Taverna para compra de melhorias permanentes, acesso ao Codex e
/// início de uma nova descida à masmorra.
class TelaTaverna extends ConsumerStatefulWidget {
  /// Cria a tela da Taverna.
  const TelaTaverna({super.key});

  @override
  ConsumerState<TelaTaverna> createState() => _TelaTavernaState();
}

class _TelaTavernaState extends ConsumerState<TelaTaverna> {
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

  void _descerMasmorra() {
    irParaEscolhaInicial(context);
  }

  @override
  Widget build(BuildContext context) {
    final meta = ref.watch(metaProvider);
    final mostrarFeitico = ref.watch(
      recursosProvider.select((r) => r.feiticoLivre),
    );
    final melhorias = [
      for (final m in Melhoria.values)
        if (mostrarFeitico || m != Melhoria.segundaFaisca) m,
    ];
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
                        'Taverna',
                        contorno: Matizes.gold.edge,
                        tamanho: 26,
                        maxLinhas: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: Espaco.s2),
                    PilulaMoeda(valor: meta.ouro),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Espaco.s4,
                    vertical: Espaco.s2,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < melhorias.length; i++) ...[
                        if (i > 0) const SizedBox(height: Espaco.s3),
                        _CardMelhoria(
                          melhoria: melhorias[i],
                          meta: meta,
                          aoComprar: () => ref
                              .read(metaProvider.notifier)
                              .comprarMelhoria(melhorias[i]),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(Espaco.s4),
                child: Row(
                  children: [
                    Chunk(
                      matiz: Matizes.navy,
                      semantica: 'Bestiário',
                      onTap: () => irParaCodex(context),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icone(NomeIcone.codex, tamanho: 20),
                          const SizedBox(width: Espaco.s2),
                          TextoContornado(
                            'Bestiário',
                            contorno: Matizes.navy.edge,
                            tamanho: 16,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Espaco.s3),
                    Expanded(
                      child: Chunk(
                        matiz: Matizes.gold,
                        lip: Lip.lg,
                        semantica: 'Descer à masmorra',
                        onTap: _descerMasmorra,
                        child: TextoContornado(
                          'Descer à masmorra',
                          contorno: Matizes.gold.edge,
                          tamanho: 17,
                          alinhamento: TextAlign.center,
                          maxLinhas: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardMelhoria extends StatelessWidget {
  const _CardMelhoria({
    required this.melhoria,
    required this.meta,
    required this.aoComprar,
  });

  final Melhoria melhoria;
  final Meta meta;
  final VoidCallback aoComprar;

  @override
  Widget build(BuildContext context) {
    final nivel = meta.nivelDe(melhoria);
    final custo = custoProximo(meta, melhoria);
    final falta = faltam(meta, melhoria);

    return Painel(
      padding: const EdgeInsets.all(Espaco.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  melhoria.nome,
                  style: const TextStyle(
                    fontFamily: Fontes.display,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: CoresJogo.tinta,
                  ),
                ),
              ),
              const SizedBox(width: Espaco.s2),
              Selo('Nível $nivel/${melhoria.nivelMaximo}', matiz: Matizes.navy),
            ],
          ),
          const SizedBox(height: Espaco.s1),
          Text(
            melhoria.descricao,
            style: const TextStyle(
              fontFamily: Fontes.texto,
              fontSize: 15,
              color: Papel.tinta2,
            ),
          ),
          const SizedBox(height: Espaco.s3),
          if (custo == null)
            const Align(
              alignment: Alignment.centerRight,
              child: Selo('Tem', matiz: Matizes.green),
            )
          else
            Row(
              children: [
                Expanded(
                  child: falta > 0
                      ? Text(
                          'Faltam $falta de ouro',
                          style: const TextStyle(
                            fontFamily: Fontes.texto,
                            fontSize: 14,
                            color: Papel.tinta2,
                          ),
                        )
                      : Text(
                          'Custo: $custo de ouro',
                          style: const TextStyle(
                            fontFamily: Fontes.texto,
                            fontSize: 14,
                            color: Papel.tinta2,
                          ),
                        ),
                ),
                const SizedBox(width: Espaco.s2),
                Chunk(
                  matiz: Matizes.green,
                  habilitado: falta == 0,
                  semantica: falta == 0
                      ? 'Comprar ${melhoria.nome} por $custo de ouro'
                      : 'Comprar ${melhoria.nome}, faltam $falta de ouro',
                  onTap: falta == 0 ? aoComprar : null,
                  child: TextoContornado(
                    falta == 0 ? 'Comprar ($custo)' : '$custo',
                    contorno: falta == 0
                        ? Matizes.green.edge
                        : Matizes.desabilitado.edge,
                    tamanho: 15,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
