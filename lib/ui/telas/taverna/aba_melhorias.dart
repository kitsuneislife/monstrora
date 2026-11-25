import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/recursos.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/taverna.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/kit/toast.dart';
import 'package:material_ui/material_ui.dart';

/// Cor de cada ramo da árvore.
Matiz matizRamo(RamoMelhoria ramo) => switch (ramo) {
  RamoMelhoria.vigor => Matizes.green,
  RamoMelhoria.garra => Matizes.red,
  RamoMelhoria.domador => Matizes.purple,
};

/// Ícone de cada melhoria nos nós da árvore.
NomeIcone iconeMelhoria(Melhoria melhoria) => switch (melhoria) {
  Melhoria.coracaoDePedra => NomeIcone.vida,
  Melhoria.peleGrossa => NomeIcone.armadura,
  Melhoria.brasaAcolhedora => NomeIcone.fogueira,
  Melhoria.bracoForte => NomeIcone.atacar,
  Melhoria.segundaFaisca => NomeIcone.feitico,
  Melhoria.instintoSelvagem => NomeIcone.machado,
  Melhoria.bolsaDeIscas => NomeIcone.isca,
  Melhoria.mochilaVelha => NomeIcone.mochila,
  Melhoria.lacoFirme => NomeIcone.amuleto,
};

/// Árvore de melhorias permanentes: três ramos (Vigor, Garra, Domador), cada
/// um com melhorias de tier 1 e uma de tier 2 que abre após
/// [Regras.investimentoTier2] níveis no ramo. Tocar num nó mostra o detalhe
/// e o botão de compra embaixo, na zona do polegar.
class AbaMelhorias extends ConsumerStatefulWidget {
  /// Cria a aba de melhorias.
  const AbaMelhorias({super.key, this.semMovimento = false});

  /// Desliga os pulos e brilhos quando o jogador pediu menos movimento.
  final bool semMovimento;

  @override
  ConsumerState<AbaMelhorias> createState() => _AbaMelhoriasState();
}

class _AbaMelhoriasState extends ConsumerState<AbaMelhorias> {
  Melhoria? _selecionada;

  /// Primeira melhoria que dá para comprar agora; senão, a primeira do ramo.
  Melhoria _sugestao(Meta meta, List<Melhoria> visiveis) {
    for (final m in visiveis) {
      if (desbloqueada(meta, m) &&
          custoProximo(meta, m) != null &&
          faltam(meta, m) == 0) {
        return m;
      }
    }
    return visiveis.first;
  }

  void _comprar(Melhoria melhoria) {
    ref.read(metaProvider.notifier).comprarMelhoria(melhoria);
    final nivel = ref.read(metaProvider).nivelDe(melhoria);
    mostrarToast(
      context,
      '${melhoria.nome}: ${melhoria.resumoEfeito(nivel)}',
      matiz: matizRamo(melhoria.ramo),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meta = ref.watch(metaProvider);
    final mostrarFeitico = ref.watch(
      recursosProvider.select((r) => r.feiticoLivre),
    );
    bool visivel(Melhoria m) => mostrarFeitico || m != Melhoria.segundaFaisca;
    final visiveis = [
      for (final ramo in RamoMelhoria.values)
        for (final m in ramo.melhorias)
          if (visivel(m)) m,
    ];
    final selecionada = _selecionada ?? _sugestao(meta, visiveis);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Espaco.s3,
        Espaco.s2,
        Espaco.s3,
        Espaco.s3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final ramo in RamoMelhoria.values) ...[
                  if (ramo != RamoMelhoria.vigor)
                    const SizedBox(width: Espaco.s2),
                  Expanded(
                    child: _Ramo(
                      ramo: ramo,
                      meta: meta,
                      melhorias: [
                        for (final m in ramo.melhorias)
                          if (visivel(m)) m,
                      ],
                      selecionada: selecionada,
                      semMovimento: widget.semMovimento,
                      aoSelecionar: (m) => setState(() => _selecionada = m),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: Espaco.s3),
          _Detalhe(
            melhoria: selecionada,
            meta: meta,
            aoComprar: () => _comprar(selecionada),
          ),
        ],
      ),
    );
  }
}

/// Uma coluna da árvore: cabeçalho do ramo, nós de tier 1, conector com o
/// progresso até o tier 2 e o nó de tier 2 por último.
class _Ramo extends StatelessWidget {
  const _Ramo({
    required this.ramo,
    required this.meta,
    required this.melhorias,
    required this.selecionada,
    required this.semMovimento,
    required this.aoSelecionar,
  });

  final RamoMelhoria ramo;
  final Meta meta;
  final List<Melhoria> melhorias;
  final Melhoria selecionada;
  final bool semMovimento;
  final ValueChanged<Melhoria> aoSelecionar;

  @override
  Widget build(BuildContext context) {
    final matiz = matizRamo(ramo);
    final tier1 = [
      for (final m in melhorias)
        if (m.tier == 1) m,
    ];
    final tier2 = [
      for (final m in melhorias)
        if (m.tier == 2) m,
    ];
    final investido = investidoNoRamo(meta, ramo);
    final aberto = investido >= Regras.investimentoTier2;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Raios.lg),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            matiz.base.withValues(alpha: 0.28),
            Matizes.navy.shade.withValues(alpha: 0.55),
          ],
        ),
        border: Border.all(
          color: matiz.top.withValues(alpha: 0.35),
          width: Contornos.sm,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Cabeçalho (mín. 46 + margem, cresce com TextScaler), conector (34)
          // e folga embaixo ficam fixos; o resto cabe em dois nós de tier 1 e
          // um de tier 2 (1,12x), cada um com ~16 de pontos e respiro. Sempre
          // dois slots de tier 1, para os tier 2 ficarem alinhados entre ramos.
          final escalaTexto = MediaQuery.textScalerOf(context).scale(16) / 16;
          final alturaCabecalho =
              (46 * escalaTexto).clamp(46.0, 72.0) + Espaco.s1 * 2;
          final livre =
              constraints.maxHeight - alturaCabecalho - 34 - Espaco.s2;
          final no = ((livre - 16 * 3) / 3.12).clamp(24.0, 72.0);
          return Column(
            children: [
              _CabecalhoRamo(ramo: ramo, matiz: matiz),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final m in tier1)
                      _No(
                        melhoria: m,
                        meta: meta,
                        tamanho: no,
                        selecionada: m == selecionada,
                        semMovimento: semMovimento,
                        onTap: () => aoSelecionar(m),
                      ),
                  ],
                ),
              ),
              _Conector(investido: investido, matiz: matiz, aberto: aberto),
              for (final m in tier2)
                Padding(
                  padding: const EdgeInsets.only(bottom: Espaco.s2),
                  child: _No(
                    melhoria: m,
                    meta: meta,
                    tamanho: no * 1.12,
                    selecionada: m == selecionada,
                    semMovimento: semMovimento,
                    onTap: () => aoSelecionar(m),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CabecalhoRamo extends StatelessWidget {
  const _CabecalhoRamo({required this.ramo, required this.matiz});

  final RamoMelhoria ramo;
  final Matiz matiz;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      label: 'Ramo ${ramo.nome}: ${ramo.lema}',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        margin: const EdgeInsets.all(Espaco.s1),
        padding: const EdgeInsets.symmetric(horizontal: Espaco.s1, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Raios.md),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [matiz.top, matiz.base],
          ),
          border: Border.all(color: matiz.edge, width: Contornos.md),
          boxShadow: [
            BoxShadow(color: matiz.shade, offset: const Offset(0, 3)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            TextoContornado(
              ramo.nome,
              contorno: matiz.edge,
              tamanho: 16,
              maxLinhas: 1,
            ),
            Text(
              ramo.lema,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: Fontes.texto,
                fontWeight: FontWeight.w700,
                fontSize: 10,
                color: CoresJogo.branco.withValues(alpha: 0.9),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Trecho entre o tier 1 e o tier 2: preenche na cor do ramo e mostra quanto
/// falta, com cadeado enquanto fechado.
class _Conector extends StatelessWidget {
  const _Conector({
    required this.investido,
    required this.matiz,
    required this.aberto,
  });

  final int investido;
  final Matiz matiz;
  final bool aberto;

  @override
  Widget build(BuildContext context) {
    final meta = Regras.investimentoTier2;
    return SizedBox(
      height: 34,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 6,
            decoration: BoxDecoration(
              color: aberto ? matiz.top : Matizes.navy.edge,
              borderRadius: BorderRadius.circular(Raios.pill),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(Espaco.s1, 2, Espaco.s2, 2),
            decoration: BoxDecoration(
              color: aberto ? matiz.base : Matizes.navy.shade,
              borderRadius: BorderRadius.circular(Raios.pill),
              border: Border.all(
                color: aberto ? matiz.edge : Matizes.navy.edge,
                width: Contornos.sm,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!aberto) ...[
                  const Icone(NomeIcone.cadeado, tamanho: 16),
                  const SizedBox(width: 2),
                ],
                TextoContornado(
                  aberto ? 'Tier 2' : '${investido.clamp(0, meta)}/$meta',
                  contorno: aberto ? matiz.edge : Matizes.navy.edge,
                  tamanho: 12,
                  maxLinhas: 1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Nó da árvore: medalhão com o ícone, pontos de nível embaixo, cadeado se
/// fechado, ponto verde se dá para comprar e anel dourado quando selecionado.
class _No extends StatelessWidget {
  const _No({
    required this.melhoria,
    required this.meta,
    required this.tamanho,
    required this.selecionada,
    required this.semMovimento,
    required this.onTap,
  });

  final Melhoria melhoria;
  final Meta meta;
  final double tamanho;
  final bool selecionada;
  final bool semMovimento;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nivel = meta.nivelDe(melhoria);
    final maximo = melhoria.nivelMaximo;
    final aberto = desbloqueada(meta, melhoria);
    final completo = nivel >= maximo;
    final compravel = aberto && !completo && faltam(meta, melhoria) == 0;
    final matiz = !aberto
        ? Matizes.desabilitado
        : (nivel > 0 ? matizRamo(melhoria.ramo) : Matizes.navy);
    final duracao = semMovimento ? Duration.zero : Tempos.pop;

    Widget medalhao = AnimatedContainer(
      duration: duracao,
      curve: Curves.easeOutCubic,
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [matiz.top, matiz.base],
        ),
        border: Border.all(
          color: selecionada
              ? Matizes.gold.top
              : (completo ? Matizes.gold.base : matiz.edge),
          width: selecionada ? Contornos.xl : Contornos.md,
        ),
        boxShadow: [
          BoxShadow(color: matiz.shade, offset: const Offset(0, Lip.sm)),
          if (selecionada)
            BoxShadow(
              color: Matizes.gold.top.withValues(alpha: 0.55),
              blurRadius: 14,
            ),
        ],
      ),
      child: Center(
        child: Opacity(
          opacity: aberto ? 1 : 0.55,
          child: Icone(iconeMelhoria(melhoria), tamanho: tamanho * 0.56),
        ),
      ),
    );

    // Pula quando o nível sobe (a chave muda e a animação recomeça).
    if (!semMovimento && nivel > 0) {
      medalhao = medalhao
          .animate(key: ValueKey('${melhoria.name}-$nivel'))
          .scaleXY(
            begin: 1.25,
            end: 1,
            duration: Tempos.pop * 2,
            curve: Curves.elasticOut,
          );
    }

    final rotulo = StringBuffer('${melhoria.nome}, nível $nivel de $maximo');
    if (!aberto) rotulo.write(', bloqueada');
    if (compravel) rotulo.write(', dá para comprar');

    return Semantics(
      button: true,
      selected: selecionada,
      label: rotulo.toString(),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedScale(
          duration: duracao,
          curve: Curves.easeOutBack,
          scale: selecionada ? 1.08 : 1,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  medalhao,
                  if (!aberto)
                    const Positioned(
                      right: -4,
                      top: -4,
                      child: Icone(NomeIcone.cadeado, tamanho: 22),
                    )
                  else if (compravel)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Matizes.green.top,
                          border: Border.all(
                            color: Matizes.green.edge,
                            width: Contornos.sm,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Espaco.s1),
              _Pontos(nivel: nivel, maximo: maximo),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pontos extends StatelessWidget {
  const _Pontos({required this.nivel, required this.maximo});

  final int nivel;
  final int maximo;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < maximo; i++)
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < nivel ? Matizes.gold.top : Matizes.navy.shade,
              border: Border.all(
                color: i < nivel ? Matizes.gold.edge : Matizes.navy.edge,
                width: 1.5,
              ),
            ),
          ),
      ],
    );
  }
}

/// Painel do nó selecionado: o que faz, o efeito atual e o próximo, e o botão
/// de compra (ou o motivo de não poder comprar).
class _Detalhe extends StatelessWidget {
  const _Detalhe({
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
    final maximo = melhoria.nivelMaximo;
    final custo = custoProximo(meta, melhoria);
    final falta = faltam(meta, melhoria);
    final aberto = desbloqueada(meta, melhoria);
    final matiz = matizRamo(melhoria.ramo);

    return Painel(
      padding: const EdgeInsets.all(Espaco.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: matiz.base,
                  border: Border.all(color: matiz.edge, width: Contornos.md),
                ),
                child: Center(
                  child: Icone(iconeMelhoria(melhoria), tamanho: 26),
                ),
              ),
              const SizedBox(width: Espaco.s2),
              Expanded(
                child: Text(
                  melhoria.nome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: Fontes.display,
                    fontWeight: FontWeight.w700,
                    fontSize: 19,
                    color: CoresJogo.tinta,
                  ),
                ),
              ),
              const SizedBox(width: Espaco.s2),
              Selo('Nível $nivel/$maximo', matiz: Matizes.navy),
            ],
          ),
          const SizedBox(height: Espaco.s2),
          Text(
            melhoria.descricao,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: Fontes.texto,
              fontSize: 14,
              color: Papel.tinta2,
            ),
          ),
          if (custo != null && nivel > 0) ...[
            const SizedBox(height: Espaco.s1),
            Text(
              'Agora ${melhoria.resumoEfeito(nivel)} · depois '
              '${melhoria.resumoEfeito(nivel + 1)}',
              style: TextStyle(
                fontFamily: Fontes.texto,
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: matiz.shade,
              ),
            ),
          ],
          const SizedBox(height: Espaco.s3),
          if (custo == null)
            Row(
              children: [
                const Selo('Tem', matiz: Matizes.green),
                const SizedBox(width: Espaco.s2),
                Expanded(
                  child: Text(
                    'No máximo: ${melhoria.resumoEfeito(nivel)}',
                    style: const TextStyle(
                      fontFamily: Fontes.texto,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: Papel.tinta2,
                    ),
                  ),
                ),
              ],
            )
          else if (!aberto)
            Chunk(
              matiz: Matizes.desabilitado,
              habilitado: false,
              raio: Raios.lg,
              semantica:
                  'Comprar ${melhoria.nome}, bloqueada: invista mais '
                  '${faltaParaDesbloquear(meta, melhoria)} em '
                  '${melhoria.ramo.nome}',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icone(NomeIcone.cadeado, tamanho: 22),
                  const SizedBox(width: Espaco.s2),
                  Flexible(
                    child: TextoContornado(
                      'Invista mais ${faltaParaDesbloquear(meta, melhoria)} '
                      'em ${melhoria.ramo.nome}',
                      contorno: Matizes.desabilitado.edge,
                      tamanho: 15,
                      maxLinhas: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            )
          else
            Chunk(
              matiz: Matizes.green,
              habilitado: falta == 0,
              raio: Raios.lg,
              lip: Lip.md,
              semantica: falta == 0
                  ? 'Comprar ${melhoria.nome} por $custo de ouro'
                  : 'Comprar ${melhoria.nome}, faltam $falta de ouro',
              onTap: falta == 0 ? aoComprar : null,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextoContornado(
                    falta == 0 ? 'Comprar' : 'Faltam $falta de ouro',
                    contorno: falta == 0
                        ? Matizes.green.edge
                        : Matizes.desabilitado.edge,
                    tamanho: 18,
                  ),
                  const SizedBox(width: Espaco.s2),
                  const Icone(NomeIcone.ouro, tamanho: 22),
                  const SizedBox(width: Espaco.s1),
                  TextoContornado(
                    '$custo',
                    contorno: falta == 0
                        ? Matizes.green.edge
                        : Matizes.desabilitado.edge,
                    tamanho: 18,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
