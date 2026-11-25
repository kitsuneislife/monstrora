import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/jogo/sprites_criaturas.dart';

/// Faixa compacta com os 3 espaços da equipe e mini barra de PV de cada criatura.
class FaixaEquipe extends StatelessWidget {
  /// Cria a faixa da equipe a partir de [heroi].
  const FaixaEquipe({
    super.key,
    required this.heroi,
    required this.reduzirMovimento,
  });

  /// Estado atual do domador com a equipe e o índice da criatura ativa.
  final Heroi heroi;

  /// Desativa animações ociosas nos retratos quando verdadeiro.
  final bool reduzirMovimento;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < Regras.maxEquipe; i++) ...[
          if (i > 0) const SizedBox(width: Espaco.s2),
          Expanded(
            child: i < heroi.equipe.length
                ? _RetratoCriatura(
                    criatura: heroi.equipe[i],
                    pvMax: heroi.pvMaxDe(heroi.equipe[i]),
                    ativa: i == heroi.ativa,
                    reduzirMovimento: reduzirMovimento,
                  )
                : const _EspacoVazioEquipe(),
          ),
        ],
      ],
    );
  }
}

class _RetratoCriatura extends StatelessWidget {
  const _RetratoCriatura({
    required this.criatura,
    required this.pvMax,
    required this.ativa,
    required this.reduzirMovimento,
  });

  final Criatura criatura;
  final int pvMax;
  final bool ativa;
  final bool reduzirMovimento;

  @override
  Widget build(BuildContext context) {
    final desmaiada = criatura.desmaiada;
    final fracao = pvMax > 0 ? (criatura.pv / pvMax).clamp(0.0, 1.0) : 0.0;
    final corBorda = ativa
        ? Matizes.gold.base
        : (desmaiada ? Matizes.desabilitado.edge : Matizes.navy.edge);
    final corFundo = desmaiada
        ? Matizes.desabilitado.base
        : (ativa ? Papel.paper : Papel.paper2);
    final corBarra = desmaiada
        ? Matizes.desabilitado.edge
        : (fracao <= 0.3 ? Matizes.red.base : Matizes.green.base);

    final retrato = MonstroMontado(
      aparencia: criatura.conteudo.aparencia,
      tamanho: 34,
      reduzirMovimento: reduzirMovimento,
      sprite: spriteCriatura(criatura.conteudo.nome),
    );

    final retratoTratado = desmaiada
        ? Opacity(
            opacity: 0.55,
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                Matizes.desabilitado.base,
                BlendMode.saturation,
              ),
              child: retrato,
            ),
          )
        : retrato;

    final statusTexto = desmaiada ? 'desmaiada' : '${criatura.pv} de $pvMax PV';
    final sufixoAtiva = ativa ? ', ativa' : '';

    return Semantics(
      container: true,
      label: '${criatura.conteudo.nome}, $statusTexto$sufixoAtiva',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Espaco.s2,
            vertical: Espaco.s1,
          ),
          decoration: BoxDecoration(
            color: corFundo,
            borderRadius: BorderRadius.circular(Raios.sm),
            border: Border.all(
              color: corBorda,
              width: ativa ? Contornos.md : Contornos.sm,
            ),
          ),
          child: Row(
            children: [
              retratoTratado,
              const SizedBox(width: Espaco.s1),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      criatura.conteudo.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: Fontes.texto,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: desmaiada ? Papel.tinta3 : CoresJogo.tinta,
                      ),
                    ),
                    const SizedBox(height: Espaco.s1),
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: Papel.paper4,
                        borderRadius: BorderRadius.circular(Raios.pill),
                      ),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: fracao,
                        child: Container(
                          decoration: BoxDecoration(
                            color: corBarra,
                            borderRadius: BorderRadius.circular(Raios.pill),
                          ),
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

class _EspacoVazioEquipe extends StatelessWidget {
  const _EspacoVazioEquipe();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Espaço livre na equipe',
      child: ExcludeSemantics(
        child: Container(
          height: 46,
          decoration: BoxDecoration(
            color: Papel.hud,
            borderRadius: BorderRadius.circular(Raios.sm),
            border: Border.all(color: Papel.tinta3, width: Contornos.sm),
          ),
          alignment: Alignment.center,
          child: const Text(
            'Livre',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: Fontes.texto,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Papel.paper4,
            ),
          ),
        ),
      ),
    );
  }
}
