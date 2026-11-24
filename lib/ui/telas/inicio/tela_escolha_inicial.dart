import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/selo_elemento.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

/// Tela de escolha da criatura inicial antes de descer à masmorra.
class TelaEscolhaInicial extends ConsumerWidget {
  /// Cria a tela de escolha entre as criaturas iniciais.
  const TelaEscolhaInicial({super.key});

  String _estiloDaInicial(Elemento elemento) {
    return switch (elemento) {
      Elemento.fogo => 'Bate forte, forte contra gelo',
      Elemento.gelo => 'Equilibrada, forte contra terra',
      Elemento.terra => 'Aguenta firme, forte contra raio',
      _ => 'Pronta para a descida',
    };
  }

  void _escolher(BuildContext context, WidgetRef ref, Elemento elemento) {
    ref
        .read(partidaProvider.notifier)
        .novaPartida(DateTime.now().microsecondsSinceEpoch, inicial: elemento);
    irParaMapa(context, substituir: true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final podeVoltar = Navigator.of(context).canPop();
    final semMovimento = reduzirMovimento(context, ref: ref);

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
                        'Escolha sua inicial',
                        contorno: Matizes.gold.edge,
                        tamanho: 24,
                        maxLinhas: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: Espaco.s4),
                child: Text(
                  'Toque na criatura que vai descer com você.',
                  style: TextStyle(
                    fontFamily: Fontes.texto,
                    fontSize: 14,
                    color: CoresJogo.branco,
                  ),
                ),
              ),
              const SizedBox(height: Espaco.s3),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    Espaco.s4,
                    0,
                    Espaco.s4,
                    Espaco.s4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < criaturasIniciais.length; i++) ...[
                        if (i > 0) const SizedBox(height: Espaco.s3),
                        _CartaInicial(
                          criatura: criaturasIniciais[i],
                          estilo: _estiloDaInicial(
                            criaturasIniciais[i].elemento,
                          ),
                          reduzirMovimento: semMovimento,
                          onTap: () => _escolher(
                            context,
                            ref,
                            criaturasIniciais[i].elemento,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartaInicial extends StatelessWidget {
  const _CartaInicial({
    required this.criatura,
    required this.estilo,
    required this.reduzirMovimento,
    required this.onTap,
  });

  final ConteudoMonstro criatura;
  final String estilo;
  final bool reduzirMovimento;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final elementoRotulo = rotuloElemento(criatura.elemento);
    return Chunk(
      matiz: Matizes.cloud,
      semantica: 'Escolher ${criatura.nome}, elemento $elementoRotulo',
      padding: const EdgeInsets.all(Espaco.s3),
      onTap: onTap,
      child: Row(
        children: [
          MonstroMontado(
            aparencia: criatura.aparencia,
            tamanho: 80,
            semantica: criatura.nome,
            reduzirMovimento: reduzirMovimento,
          ),
          const SizedBox(width: Espaco.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: Espaco.s2,
                  runSpacing: Espaco.s1,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextoContornado(
                      criatura.nome,
                      contorno: Matizes.navy.edge,
                      tamanho: 20,
                      maxLinhas: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SeloElemento(criatura.elemento),
                  ],
                ),
                const SizedBox(height: Espaco.s1),
                Text(
                  estilo,
                  style: const TextStyle(
                    fontFamily: Fontes.texto,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: CoresJogo.tinta,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
