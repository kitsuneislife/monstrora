import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';

export 'package:masmorra_viva/game/modelos/item.dart' show Raridade;

/// Cartão de item estilizado pela [raridade], com modo completo e compacto.
///
/// Exibe sempre o rótulo escrito da raridade em um [Selo], além de selos para
/// [slot], [bonus] e [efeito] opcional, garantindo que a cor nunca seja a única
/// pista visual.
class ItemCard extends StatelessWidget {
  /// Cria um cartão visual de item no estilo Stud UI.
  const ItemCard({
    super.key,
    required this.nome,
    required this.raridade,
    required this.slot,
    required this.bonus,
    this.efeito,
    required this.descricao,
    this.icone,
    this.iconeWidget,
    this.compacto = false,
    this.onTap,
    this.selecionado = false,
  });

  /// Nome do item exibido no cabeçalho em fonte display.
  final String nome;

  /// Raridade visual usada para borda, brilho, fundo e selo escrito.
  final Raridade raridade;

  /// Nome do slot do item exibido em [Selo] (ex.: `Arma`, `Amuleto`).
  final String slot;

  /// Bônus numérico formatado exibido em [Selo] (ex.: `+3 ATQ`).
  final String bonus;

  /// Efeito especial opcional exibido em [Selo] quando preenchido.
  final String? efeito;

  /// Descrição do item exibida em fonte de texto.
  final String descricao;

  /// Identificador opcional de ícone SVG do kit.
  final NomeIcone? icone;

  /// Widget de ícone customizado; tem prioridade sobre [icone].
  final Widget? iconeWidget;

  /// Quando verdadeiro, usa layout condensado para mochila e Codex.
  final bool compacto;

  /// Callback de toque; quando definido, ativa semântica de botão e alvo mínimo.
  final VoidCallback? onTap;

  /// Quando verdadeiro, desenha um anel externo de seleção.
  final bool selecionado;

  static const double _escalaMaxima = 1.3;
  static const double _tamanhoIconeBoxCompacto = Espaco.s12;
  static const double _tamanhoIconeBoxCompleto = Espaco.s12 + Espaco.s2;
  static const double _alturaFaixaTopo = Espaco.s1 + 2;
  static const double _alturaBrilhoFaixa = 2;

  CorRaridade _corDaRaridade() {
    return switch (raridade) {
      Raridade.comum => Raridades.comum,
      Raridade.incomum => Raridades.incomum,
      Raridade.raro => Raridades.raro,
      Raridade.epico => Raridades.epico,
      Raridade.lendario => Raridades.lendario,
    };
  }

  @override
  Widget build(BuildContext context) {
    final CorRaridade cor = _corDaRaridade();
    final TextScaler escala = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: _escalaMaxima);

    final String? efeitoLimpo = efeito?.trim();
    final bool temEfeito = efeitoLimpo != null && efeitoLimpo.isNotEmpty;

    final Widget? iconeResolvido =
        iconeWidget ??
        (icone != null
            ? Icone(icone!, tamanho: compacto ? Espaco.s6 : Espaco.s8)
            : null);

    final List<Widget> selosAtributos = [
      if (compacto) Selo(cor.rotulo, matiz: cor.matiz),
      Selo(slot, matiz: Matizes.navy),
      Selo(bonus, matiz: Matizes.green),
      if (temEfeito) Selo(efeitoLimpo, matiz: Matizes.purple),
    ];

    final Text tituloWidget = Text(
      nome,
      textScaler: escala,
      maxLines: compacto ? 1 : 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: Fontes.display,
        fontWeight: FontWeight.w700,
        fontSize: compacto ? 16 : 19,
        color: CoresJogo.tinta,
        height: 1.15,
      ),
    );

    final Text descricaoWidget = Text(
      descricao,
      textScaler: escala,
      maxLines: compacto ? 2 : null,
      overflow: compacto ? TextOverflow.ellipsis : null,
      style: TextStyle(
        fontFamily: Fontes.texto,
        fontSize: compacto ? 13 : 15,
        color: CoresJogo.tinta,
        height: compacto ? 1.25 : 1.35,
      ),
    );

    final Widget conteudoInterno = compacto
        ? _ConteudoCompacto(
            cor: cor,
            icone: iconeResolvido,
            titulo: tituloWidget,
            selos: selosAtributos,
            descricao: descricaoWidget,
          )
        : _ConteudoCompleto(
            cor: cor,
            icone: iconeResolvido,
            titulo: tituloWidget,
            seloRaridade: Selo(cor.rotulo, matiz: cor.matiz),
            selosAtributos: selosAtributos,
            descricao: descricaoWidget,
          );

    final double raio = compacto ? Raios.md : Raios.lg;
    final double larguraBorda = compacto ? Contornos.sm : Contornos.md;
    final Color topoFundo = Color.lerp(Papel.paper, cor.glow, 0.08)!;
    final Color baseFundo = Color.lerp(Papel.paper, cor.glow, 0.24)!;
    final double opacidadeBrilho = raridade == Raridade.comum ? 0.35 : 0.65;
    final double raioBrilho = raridade == Raridade.comum ? 6 : 14;

    final Widget cartao = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(raio),
        boxShadow: [
          BoxShadow(color: cor.edge, offset: const Offset(0, Lip.sm)),
          BoxShadow(
            color: cor.glow.withValues(alpha: opacidadeBrilho),
            blurRadius: raioBrilho,
            spreadRadius: raridade == Raridade.comum ? 0 : 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(raio),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(raio),
            border: Border.all(color: cor.edge, width: larguraBorda),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [topoFundo, baseFundo],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(color: cor.base),
                  child: const SizedBox(
                    height: _alturaFaixaTopo,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        height: _alturaBrilhoFaixa,
                        width: double.infinity,
                        child: ColoredBox(color: CoresJogo.brilhoTopo),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(compacto ? Espaco.s3 : Espaco.s4),
                  child: conteudoInterno,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final double raioAnel = raio + Espaco.s1 + Contornos.sm;
    Widget resultado = DecoratedBox(
      decoration: selecionado
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(raioAnel),
              border: Border.all(color: Matizes.sky.base, width: Contornos.md),
              boxShadow: [
                BoxShadow(
                  color: Matizes.sky.top.withValues(alpha: 0.55),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            )
          : const BoxDecoration(),
      child: Padding(
        padding: const EdgeInsets.all(Espaco.s1 + Contornos.sm),
        child: cartao,
      ),
    );

    final String rotuloSemantica = [
      nome,
      cor.rotulo,
      slot,
      bonus,
      if (temEfeito) efeitoLimpo,
      descricao,
    ].join(', ');

    if (onTap != null) {
      return Semantics(
        container: true,
        button: true,
        selected: selecionado,
        label: rotuloSemantica,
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
            child: resultado,
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      selected: selecionado ? true : null,
      label: rotuloSemantica,
      excludeSemantics: true,
      child: resultado,
    );
  }
}

class _ConteudoCompleto extends StatelessWidget {
  const _ConteudoCompleto({
    required this.cor,
    required this.icone,
    required this.titulo,
    required this.seloRaridade,
    required this.selosAtributos,
    required this.descricao,
  });

  final CorRaridade cor;
  final Widget? icone;
  final Widget titulo;
  final Widget seloRaridade;
  final List<Widget> selosAtributos;
  final Widget descricao;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (icone != null) ...[
              _MolduraIcone(
                cor: cor,
                tamanho: ItemCard._tamanhoIconeBoxCompleto,
                child: icone!,
              ),
              const SizedBox(width: Espaco.s3),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  titulo,
                  const SizedBox(height: Espaco.s1),
                  seloRaridade,
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: Espaco.s3),
        Wrap(
          spacing: Espaco.s2,
          runSpacing: Espaco.s1,
          children: selosAtributos,
        ),
        const SizedBox(height: Espaco.s3),
        descricao,
      ],
    );
  }
}

class _ConteudoCompacto extends StatelessWidget {
  const _ConteudoCompacto({
    required this.cor,
    required this.icone,
    required this.titulo,
    required this.selos,
    required this.descricao,
  });

  final CorRaridade cor;
  final Widget? icone;
  final Widget titulo;
  final List<Widget> selos;
  final Widget descricao;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icone != null) ...[
          _MolduraIcone(
            cor: cor,
            tamanho: ItemCard._tamanhoIconeBoxCompacto,
            child: icone!,
          ),
          const SizedBox(width: Espaco.s3),
        ],
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titulo,
              const SizedBox(height: Espaco.s1),
              Wrap(spacing: Espaco.s1, runSpacing: Espaco.s1, children: selos),
              const SizedBox(height: Espaco.s1),
              descricao,
            ],
          ),
        ),
      ],
    );
  }
}

class _MolduraIcone extends StatelessWidget {
  const _MolduraIcone({
    required this.cor,
    required this.tamanho,
    required this.child,
  });

  final CorRaridade cor;
  final double tamanho;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Color fundo = Color.lerp(Papel.paper, cor.glow, 0.35)!;
    return Container(
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(Espaco.s1),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(Raios.md),
        border: Border.all(color: cor.edge, width: Contornos.sm),
        boxShadow: [
          BoxShadow(color: cor.glow.withValues(alpha: 0.55), blurRadius: 6),
        ],
      ),
      child: child,
    );
  }
}
