import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/jogo/sprites_criaturas.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/pilula_moeda.dart';
import 'package:masmorra_viva/ui/kit/selo_elemento.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';

/// Barra superior de uma linha: medalhões da equipe, iscas, poções, ouro e mochila.
///
/// Cada medalhão tem o anel na cor do elemento, uma mini barra de PV e o nível;
/// a criatura ativa ganha anel dourado, brilho e fica um pouco maior. Criaturas
/// desmaiadas aparecem dessaturadas. Encolhe por inteiro em telas estreitas.
class BarraTopo extends StatelessWidget {
  /// Cria a barra a partir do estado do [heroi] e do [ouro] da meta.
  const BarraTopo({
    super.key,
    required this.heroi,
    required this.ouro,
    this.chaveMoeda,
    this.aoAbrirMochila,
    this.mochilaHabilitada = true,
    this.reduzirMovimento = false,
  });

  /// Domador com a equipe, o índice da ativa, iscas e poções.
  final Heroi heroi;

  /// Ouro exibido na [PilulaMoeda].
  final int ouro;

  /// Chave global repassada à [PilulaMoeda] para as moedas voadoras.
  final GlobalKey? chaveMoeda;

  /// Ação do botão da mochila; nula esconde o botão.
  final VoidCallback? aoAbrirMochila;

  /// Quando falso, o botão da mochila aparece desabilitado.
  final bool mochilaHabilitada;

  /// Desliga as transições e a respiração dos retratos.
  final bool reduzirMovimento;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        Espaco.s3,
        Espaco.s2,
        Espaco.s3,
        Espaco.s2,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            CoresJogo.noiteTopo.withValues(alpha: 0.9),
            CoresJogo.noiteBase.withValues(alpha: 0.85),
          ],
        ),
        border: Border(
          bottom: BorderSide(color: Matizes.navy.edge, width: Contornos.md),
        ),
        boxShadow: const [
          BoxShadow(
            color: CoresJogo.sombraDifusa,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < Regras.maxEquipe; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    if (i < heroi.equipe.length)
                      MedalhaoCriatura(
                        criatura: heroi.equipe[i],
                        pvMax: heroi.pvMaxDe(heroi.equipe[i]),
                        ativa: i == heroi.ativa,
                        reduzirMovimento: reduzirMovimento,
                      )
                    else
                      const _MedalhaoVazio(),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: Espaco.s2),
          _Contadores(iscas: heroi.iscas, pocoes: heroi.pocoes),
          const SizedBox(width: Espaco.s2),
          PilulaMoeda(valor: ouro, chaveAlvo: chaveMoeda),
          if (aoAbrirMochila != null) ...[
            const SizedBox(width: Espaco.s2),
            Chunk(
              matiz: Matizes.navy,
              raio: Raios.md,
              lip: Lip.sm,
              padding: const EdgeInsets.all(Espaco.s2),
              semantica: 'Abrir mochila',
              habilitado: mochilaHabilitada,
              onTap: mochilaHabilitada ? aoAbrirMochila : null,
              child: const Icone(NomeIcone.mochila, tamanho: 24),
            ),
          ],
        ],
      ),
    );
  }
}

/// Retrato redondo de uma criatura com anel do elemento, mini PV e nível.
class MedalhaoCriatura extends StatelessWidget {
  /// Cria o medalhão de [criatura] com [pvMax] já somado aos bônus da equipe.
  const MedalhaoCriatura({
    super.key,
    required this.criatura,
    required this.pvMax,
    required this.ativa,
    this.reduzirMovimento = false,
  });

  /// Criatura exibida.
  final Criatura criatura;

  /// PV máximo efetivo da criatura.
  final int pvMax;

  /// Destaca o medalhão como a criatura em campo.
  final bool ativa;

  /// Desliga as transições e a respiração do retrato.
  final bool reduzirMovimento;

  static const double _diametroAtiva = 50;
  static const double _diametro = 42;

  @override
  Widget build(BuildContext context) {
    final desmaiada = criatura.desmaiada;
    final matiz = desmaiada
        ? Matizes.desabilitado
        : matizElemento(criatura.elemento);
    final diametro = ativa ? _diametroAtiva : _diametro;
    final fracao = pvMax > 0 ? (criatura.pv / pvMax).clamp(0.0, 1.0) : 0.0;
    final duracao = reduzirMovimento ? Duration.zero : Tempos.pop;

    Widget retrato = MonstroMontado(
      aparencia: criatura.conteudo.aparencia,
      sprite: spriteCriatura(criatura.conteudo.nome),
      tamanho: diametro - 8,
      reduzirMovimento: reduzirMovimento || !ativa,
      evoluida: criatura.evoluida,
    );
    if (desmaiada) {
      retrato = Opacity(
        opacity: 0.5,
        child: ColorFiltered(
          colorFilter: ColorFilter.mode(
            Matizes.desabilitado.base,
            BlendMode.saturation,
          ),
          child: retrato,
        ),
      );
    }

    final estado = desmaiada ? 'desmaiada' : '${criatura.pv} de $pvMax PV';
    return Semantics(
      container: true,
      label:
          '${criatura.conteudo.nome}, nível ${criatura.nivel}, '
          '$estado${ativa ? ', ativa' : ''}',
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: duracao,
          curve: Curves.easeOutBack,
          width: diametro + 8,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  AnimatedContainer(
                    duration: duracao,
                    curve: Curves.easeOutBack,
                    width: diametro,
                    height: diametro,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.3, -0.4),
                        radius: 0.95,
                        colors: desmaiada
                            ? [Papel.paper3, Papel.paper4]
                            : [Papel.paper, matiz.top],
                      ),
                      border: Border.all(
                        color: ativa ? Matizes.gold.base : matiz.edge,
                        width: ativa ? Contornos.lg : Contornos.md,
                      ),
                      boxShadow: [
                        if (ativa)
                          BoxShadow(
                            color: Matizes.gold.top.withValues(alpha: 0.75),
                            blurRadius: 12,
                            spreadRadius: 1,
                          ),
                        BoxShadow(
                          color: matiz.edge,
                          offset: const Offset(0, Lip.sm),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: ClipOval(child: retrato),
                  ),
                  Positioned(
                    right: -6,
                    top: -4,
                    child: _SeloNivel(
                      nivel: criatura.nivel,
                      matiz: ativa ? Matizes.gold : matiz,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Espaco.s1 + 2),
              _MiniPv(
                fracao: fracao,
                desmaiada: desmaiada,
                largura: diametro,
                duracao: reduzirMovimento ? Duration.zero : Tempos.barraValor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SeloNivel extends StatelessWidget {
  const _SeloNivel({required this.nivel, required this.matiz});

  final int nivel;
  final Matiz matiz;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: Espaco.s1),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [matiz.top, matiz.base],
        ),
        borderRadius: BorderRadius.circular(Raios.pill),
        border: Border.all(color: matiz.edge, width: Contornos.sm),
      ),
      child: TextoContornado('$nivel', contorno: matiz.edge, tamanho: 11),
    );
  }
}

class _MiniPv extends StatelessWidget {
  const _MiniPv({
    required this.fracao,
    required this.desmaiada,
    required this.largura,
    required this.duracao,
  });

  final double fracao;
  final bool desmaiada;
  final double largura;
  final Duration duracao;

  @override
  Widget build(BuildContext context) {
    final matiz = desmaiada
        ? Matizes.desabilitado
        : fracao <= 0.3
        ? Matizes.red
        : fracao <= 0.6
        ? Matizes.gold
        : Matizes.green;
    return AnimatedContainer(
      duration: duracao,
      width: largura,
      height: 8,
      decoration: BoxDecoration(
        color: CoresJogo.noiteBase,
        borderRadius: BorderRadius.circular(Raios.pill),
        border: Border.all(color: Papel.tinta, width: Contornos.sm / 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Raios.pill),
        child: Align(
          alignment: Alignment.centerLeft,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: fracao),
            duration: duracao,
            curve: Curves.easeOut,
            builder: (context, valor, _) => FractionallySizedBox(
              widthFactor: valor,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [matiz.top, matiz.base],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MedalhaoVazio extends StatelessWidget {
  const _MedalhaoVazio();

  static const double _diametroVazio = 34;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Espaço livre na equipe',
      child: ExcludeSemantics(
        child: SizedBox(
          width: _diametroVazio + 4,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: _diametroVazio,
                height: _diametroVazio,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: CoresJogo.branco.withValues(alpha: 0.2),
                  border: Border.all(color: Papel.tinta3, width: Contornos.sm),
                ),
                alignment: Alignment.center,
                child: const Text(
                  '+',
                  style: TextStyle(
                    fontFamily: Fontes.display,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Papel.tinta3,
                    height: 1,
                  ),
                ),
              ),
              const SizedBox(height: Espaco.s1 + 2 + 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _Contadores extends StatelessWidget {
  const _Contadores({required this.iscas, required this.pocoes});

  final int iscas;
  final int pocoes;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$iscas iscas, $pocoes poções',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Espaco.s2,
            vertical: Espaco.s1,
          ),
          decoration: BoxDecoration(
            color: CoresJogo.noiteBase.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(Raios.sm),
            border: Border.all(color: Matizes.navy.edge, width: Contornos.sm),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Contador(icone: NomeIcone.isca, valor: iscas),
              const SizedBox(height: 2),
              _Contador(icone: NomeIcone.item, valor: pocoes),
            ],
          ),
        ),
      ),
    );
  }
}

class _Contador extends StatelessWidget {
  const _Contador({required this.icone, required this.valor});

  final NomeIcone icone;
  final int valor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icone(icone, tamanho: 18),
        const SizedBox(width: 3),
        TextoContornado(
          '$valor',
          contorno: Matizes.navy.edge,
          tamanho: 14,
          cor: valor == 0 ? Papel.paper4 : CoresJogo.branco,
        ),
      ],
    );
  }
}
