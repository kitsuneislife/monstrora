import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

/// Abas do hub da Taverna, na ordem em que aparecem na barra.
enum AbaTaverna {
  melhorias('Melhorias', NomeIcone.caneca),
  descer('Descer', NomeIcone.espada),
  bestiario('Bestiário', NomeIcone.codex);

  const AbaTaverna(this.rotulo, this.icone);

  /// Rótulo exibido sob o ícone e lido pelo leitor de tela.
  final String rotulo;

  /// Ícone da aba.
  final NomeIcone icone;
}

/// Barra de navegação de baixo, no padrão de hub de jogo mobile: a aba
/// selecionada sobe num bloco colorido com rótulo; as outras mostram só o
/// ícone. A aba Descer usa dourado, a cor reservada à ação principal.
class BarraAbas extends StatelessWidget {
  /// Cria a barra com [selecionada] destacada.
  const BarraAbas({
    super.key,
    required this.selecionada,
    required this.aoSelecionar,
    this.semMovimento = false,
  });

  /// Aba ativa.
  final AbaTaverna selecionada;

  /// Chamado ao tocar numa aba.
  final ValueChanged<AbaTaverna> aoSelecionar;

  /// Desliga as transições quando o jogador pediu menos movimento.
  final bool semMovimento;

  @override
  Widget build(BuildContext context) {
    final baixo = MediaQuery.paddingOf(context).bottom;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [CoresJogo.noiteTopo, CoresJogo.noiteBase],
        ),
        border: Border(
          top: BorderSide(color: Matizes.navy.edge, width: Contornos.lg),
        ),
        boxShadow: const [
          BoxShadow(
            color: CoresJogo.sombraDifusa,
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          Espaco.s2,
          Espaco.s2,
          Espaco.s2,
          Espaco.s2 + baixo,
        ),
        child: Row(
          children: [
            for (final aba in AbaTaverna.values)
              Expanded(
                child: _ItemAba(
                  aba: aba,
                  selecionada: aba == selecionada,
                  semMovimento: semMovimento,
                  onTap: () => aoSelecionar(aba),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ItemAba extends StatelessWidget {
  const _ItemAba({
    required this.aba,
    required this.selecionada,
    required this.semMovimento,
    required this.onTap,
  });

  final AbaTaverna aba;
  final bool selecionada;
  final bool semMovimento;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duracao = semMovimento ? Duration.zero : Tempos.pop;
    final destaque = aba == AbaTaverna.descer ? Matizes.gold : Matizes.sky;
    final matiz = selecionada ? destaque : Matizes.navy;
    // Cada aba é um bloco Stud UI (gradiente, brilho e lip); a selecionada
    // ganha cor e rótulo, e as outras ficam no azul-noite da barra.
    return Semantics(
      selected: selecionada,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Espaco.s1),
        child: AnimatedPadding(
          duration: duracao,
          curve: Curves.easeOutBack,
          padding: EdgeInsets.only(top: selecionada ? 0 : Espaco.s1),
          child: SizedBox(
            height: selecionada ? 68 : 64,
            child: Chunk(
              matiz: matiz,
              raio: Raios.lg,
              lip: selecionada ? Lip.md : Lip.sm,
              semantica: aba.rotulo,
              padding: const EdgeInsets.symmetric(horizontal: Espaco.s1),
              onTap: onTap,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedScale(
                    duration: duracao,
                    curve: Curves.easeOutBack,
                    scale: selecionada ? 1.1 : 0.95,
                    child: Opacity(
                      opacity: selecionada ? 1 : 0.8,
                      child: Icone(aba.icone, tamanho: selecionada ? 28 : 30),
                    ),
                  ),
                  if (selecionada) ...[
                    const SizedBox(height: 2),
                    TextoContornado(
                      aba.rotulo,
                      contorno: matiz.edge,
                      tamanho: 13,
                      maxLinhas: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
