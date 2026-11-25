import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/tipos.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/jogo/sprites_criaturas.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/selo_elemento.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

/// Abre a folha modal para escolher qual criatura da equipe entra em campo.
///
/// Devolve o índice escolhido em [Heroi.equipe], ou `null` ao cancelar.
/// Com [soltar], a folha pergunta quem sai da equipe para a nova criatura
/// entrar: todas as criaturas ficam escolhíveis.
Future<int?> mostrarFolhaTroca(
  BuildContext context, {
  required Heroi heroi,
  required Elemento elementoInimigo,
  required bool reduzirMovimento,
  Criatura? soltar,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Papel.paper.withValues(alpha: 0),
    barrierColor: Papel.scrim,
    builder: (sheetContext) {
      return FolhaTroca(
        heroi: heroi,
        elementoInimigo: elementoInimigo,
        reduzirMovimento: reduzirMovimento,
        soltar: soltar,
        onEscolher: (indice) => Navigator.of(sheetContext).pop(indice),
        onCancelar: () => Navigator.of(sheetContext).pop(),
      );
    },
  );
}

/// Folha de seleção de criatura para troca em combate.
class FolhaTroca extends StatelessWidget {
  /// Cria a folha com as criaturas de [heroi] comparadas a [elementoInimigo].
  const FolhaTroca({
    super.key,
    required this.heroi,
    required this.elementoInimigo,
    required this.reduzirMovimento,
    required this.onEscolher,
    required this.onCancelar,
    this.soltar,
  });

  /// Criatura recém-domada esperando vaga; ativa o modo "quem sai".
  final Criatura? soltar;

  /// Estado atual do domador e sua equipe.
  final Heroi heroi;

  /// Elemento do inimigo atual para exibir a vantagem de cada criatura.
  final Elemento elementoInimigo;

  /// Desativa animações ociosas nos retratos quando verdadeiro.
  final bool reduzirMovimento;

  /// Callback chamado com o índice da criatura escolhida.
  final void Function(int indice) onEscolher;

  /// Callback chamado ao fechar a folha sem trocar.
  final VoidCallback onCancelar;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(Espaco.s3),
        child: SingleChildScrollView(
          child: Painel(
            titulo: soltar == null ? 'Trocar criatura' : 'Equipe cheia',
            matizTitulo: Matizes.sky,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (soltar case final nova?) ...[
                  Text(
                    'Quem sai para ${nova.conteudo.nome} entrar?',
                    style: const TextStyle(color: CoresJogo.tinta),
                  ),
                  const SizedBox(height: Espaco.s2),
                ],
                for (var i = 0; i < heroi.equipe.length; i++) ...[
                  if (i > 0) const SizedBox(height: Espaco.s2),
                  _OpcaoCriaturaTroca(
                    criatura: heroi.equipe[i],
                    pvMax: heroi.pvMaxDe(heroi.equipe[i]),
                    ativa: i == heroi.ativa,
                    livre: soltar != null,
                    elementoInimigo: elementoInimigo,
                    reduzirMovimento: reduzirMovimento,
                    onTap: () => onEscolher(i),
                  ),
                ],
                const SizedBox(height: Espaco.s3),
                Chunk(
                  matiz: Matizes.navy,
                  semantica: soltar == null
                      ? 'Cancelar troca'
                      : 'Soltar a criatura nova',
                  onTap: onCancelar,
                  child: TextoContornado(
                    soltar == null ? 'Cancelar' : 'Soltar a nova',
                    contorno: Matizes.navy.edge,
                    tamanho: 15,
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

class _OpcaoCriaturaTroca extends StatelessWidget {
  const _OpcaoCriaturaTroca({
    required this.criatura,
    required this.pvMax,
    required this.ativa,
    required this.livre,
    required this.elementoInimigo,
    required this.reduzirMovimento,
    required this.onTap,
  });

  final Criatura criatura;
  final int pvMax;
  final bool ativa;

  /// Torna a opção escolhível mesmo ativa ou desmaiada (modo "quem sai").
  final bool livre;
  final Elemento elementoInimigo;
  final bool reduzirMovimento;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final desmaiada = criatura.desmaiada;
    final habilitado = livre || (!ativa && !desmaiada);
    final mult = multiplicadorTipo(criatura.elemento, elementoInimigo);
    final vantagemTexto = mult > 1 ? 'Forte' : (mult < 1 ? 'Fraco' : null);
    final fracao = pvMax > 0 ? (criatura.pv / pvMax).clamp(0.0, 1.0) : 0.0;

    final statusTexto = desmaiada ? 'desmaiada' : '${criatura.pv} de $pvMax PV';
    final sufixoAtiva = ativa ? ', ativa' : '';
    final sufixoVantagem = vantagemTexto != null ? ', $vantagemTexto' : '';

    return Chunk(
      matiz: Matizes.cloud,
      habilitado: habilitado,
      semantica:
          'Trocar para ${criatura.conteudo.nome}, nível ${criatura.nivel}, $statusTexto$sufixoAtiva$sufixoVantagem',
      padding: const EdgeInsets.all(Espaco.s2),
      onTap: onTap,
      child: Row(
        children: [
          Opacity(
            opacity: desmaiada ? 0.5 : 1.0,
            child: MonstroMontado(
              aparencia: criatura.conteudo.aparencia,
              sprite: spriteCriatura(criatura.conteudo.nome),
              tamanho: 52,
              reduzirMovimento: reduzirMovimento,
            ),
          ),
          const SizedBox(width: Espaco.s2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: Espaco.s1,
                  runSpacing: Espaco.s1,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${criatura.conteudo.nome} · Nv. ${criatura.nivel}',
                      style: TextStyle(
                        fontFamily: Fontes.texto,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: desmaiada ? Papel.tinta3 : CoresJogo.tinta,
                      ),
                    ),
                    SeloElemento(criatura.elemento),
                    if (vantagemTexto != null)
                      Selo(
                        vantagemTexto,
                        matiz: mult > 1 ? Matizes.green : Matizes.red,
                      ),
                    if (ativa) const Selo('Ativa', matiz: Matizes.gold),
                    if (desmaiada)
                      const Selo('Desmaiada', matiz: Matizes.desabilitado),
                  ],
                ),
                const SizedBox(height: Espaco.s1),
                Row(
                  children: [
                    Text(
                      'PV ${criatura.pv}/$pvMax',
                      style: TextStyle(
                        fontFamily: Fontes.texto,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: desmaiada ? Papel.tinta3 : Papel.tinta2,
                      ),
                    ),
                    const SizedBox(width: Espaco.s2),
                    Expanded(
                      child: Container(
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
                              color: desmaiada
                                  ? Matizes.desabilitado.edge
                                  : Matizes.green.base,
                              borderRadius: BorderRadius.circular(Raios.pill),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
