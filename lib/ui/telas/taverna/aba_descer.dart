import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/taverna.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/jogo/sprites_criaturas.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/selo_elemento.dart';
import 'package:masmorra_viva/ui/kit/seta.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

/// Frase curta do estilo de jogo de cada inicial.
String estiloDaInicial(Elemento elemento) {
  return switch (elemento) {
    Elemento.fogo => 'Bate forte, forte contra gelo',
    Elemento.gelo => 'Equilibrada, forte contra terra',
    Elemento.terra => 'Aguenta firme, forte contra raio',
    _ => 'Pronta para a descida',
  };
}

/// Aba central do hub: vitrine da criatura inicial num pedestal, troca por
/// setas, deslize ou fichas, e o botão dourado que começa a partida.
class AbaDescer extends ConsumerStatefulWidget {
  /// Cria a aba Descer.
  const AbaDescer({super.key, required this.semMovimento});

  /// Desliga animações decorativas.
  final bool semMovimento;

  @override
  ConsumerState<AbaDescer> createState() => _AbaDescerState();
}

class _AbaDescerState extends ConsumerState<AbaDescer> {
  late final PageController _paginas;
  int _indice = 0;

  @override
  void initState() {
    super.initState();
    _paginas = PageController();
  }

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  void _irPara(int indice) {
    final alvo = indice.clamp(0, criaturasIniciais.length - 1);
    if (alvo == _indice) return;
    if (widget.semMovimento) {
      _paginas.jumpToPage(alvo);
    } else {
      _paginas.animateToPage(
        alvo,
        duration: Tempos.pop * 1.5,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _descer(ConteudoMonstro criatura) {
    ref
        .read(partidaProvider.notifier)
        .novaPartida(
          DateTime.now().microsecondsSinceEpoch,
          inicial: criatura.elemento,
        );
    irParaMapa(context);
  }

  @override
  Widget build(BuildContext context) {
    final criatura = criaturasIniciais[_indice];
    final matiz = matizElemento(criatura.elemento);
    final meta = ref.watch(metaProvider);
    final heroi = heroiInicial(meta, inicial: criatura.elemento);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compacta = constraints.maxHeight < 470;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: _Palco(
                      matiz: matiz,
                      semMovimento: widget.semMovimento,
                    ),
                  ),
                  PageView.builder(
                    controller: _paginas,
                    itemCount: criaturasIniciais.length,
                    onPageChanged: (i) => setState(() => _indice = i),
                    itemBuilder: (context, i) => _Vitrine(
                      criatura: criaturasIniciais[i],
                      semMovimento: widget.semMovimento,
                    ),
                  ),
                  Positioned(
                    left: Espaco.s3,
                    child: _BotaoSeta(
                      direcao: DirecaoSeta.esquerda,
                      habilitado: _indice > 0,
                      semantica: 'Inicial anterior',
                      onTap: () => _irPara(_indice - 1),
                    ),
                  ),
                  Positioned(
                    right: Espaco.s3,
                    child: _BotaoSeta(
                      direcao: DirecaoSeta.direita,
                      habilitado: _indice < criaturasIniciais.length - 1,
                      semantica: 'Próxima inicial',
                      onTap: () => _irPara(_indice + 1),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Espaco.s4,
                Espaco.s2,
                Espaco.s4,
                Espaco.s4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: TextoContornado(
                          criatura.nome,
                          contorno: matiz.edge,
                          tamanho: compacta ? 26 : 32,
                          maxLinhas: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: Espaco.s2),
                      SeloElemento(criatura.elemento),
                    ],
                  ),
                  Text(
                    estiloDaInicial(criatura.elemento),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: Fontes.texto,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: Papel.paper3,
                    ),
                  ),
                  const SizedBox(height: Espaco.s3),
                  Row(
                    children: [
                      Expanded(
                        child: _Atributo(
                          icone: NomeIcone.vida,
                          rotulo: 'PV',
                          valor: heroi.pvMax,
                        ),
                      ),
                      const SizedBox(width: Espaco.s2),
                      Expanded(
                        child: _Atributo(
                          icone: NomeIcone.atacar,
                          rotulo: 'ATQ',
                          valor: heroi.atqEfetivo,
                        ),
                      ),
                      const SizedBox(width: Espaco.s2),
                      Expanded(
                        child: _Atributo(
                          icone: NomeIcone.defender,
                          rotulo: 'DEF',
                          valor: heroi.defEfetiva,
                        ),
                      ),
                    ],
                  ),
                  if (!compacta) ...[
                    const SizedBox(height: Espaco.s3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < criaturasIniciais.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Espaco.s2,
                            ),
                            child: _Ficha(
                              criatura: criaturasIniciais[i],
                              selecionada: i == _indice,
                              semMovimento: widget.semMovimento,
                              onTap: () => _irPara(i),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: Espaco.s4),
                  Chunk(
                    matiz: Matizes.gold,
                    lip: Lip.lg,
                    raio: Raios.xl,
                    semantica: 'Descer com ${criatura.nome}',
                    padding: const EdgeInsets.symmetric(vertical: Espaco.s3),
                    onTap: () => _descer(criatura),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icone(NomeIcone.espada, tamanho: 30),
                        const SizedBox(width: Espaco.s3),
                        Flexible(
                          child: TextoContornado(
                            'Descer',
                            contorno: Matizes.gold.edge,
                            tamanho: 28,
                            maxLinhas: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Fundo do palco: halo na cor do elemento e o pedestal de pedra.
class _Palco extends StatelessWidget {
  const _Palco({required this.matiz, required this.semMovimento});

  final Matiz matiz;
  final bool semMovimento;

  @override
  Widget build(BuildContext context) {
    final duracao = semMovimento ? Duration.zero : Tempos.pop * 2;
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, c) {
          final largura = (c.maxWidth * 0.7).clamp(160.0, 320.0);
          return Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: AnimatedContainer(
                  duration: duracao,
                  decoration: BoxDecoration(
                    // O raio é fração do lado menor: com 0.5 o halo some
                    // antes das bordas do palco, sem virar um retângulo.
                    gradient: RadialGradient(
                      center: const Alignment(0, 0.1),
                      radius: 0.5,
                      colors: [
                        matiz.base.withValues(alpha: 0.6),
                        matiz.base.withValues(alpha: 0.25),
                        matiz.base.withValues(alpha: 0),
                      ],
                      stops: const [0, 0.55, 1],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: c.maxHeight * 0.08,
                child: Container(
                  width: largura,
                  height: largura * 0.2,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.all(
                      Radius.elliptical(largura / 2, largura * 0.1),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Matizes.navy.top, Matizes.navy.shade],
                    ),
                    border: Border.all(
                      color: Matizes.navy.edge,
                      width: Contornos.lg,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: matiz.top.withValues(alpha: 0.45),
                        blurRadius: 24,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Vitrine extends StatelessWidget {
  const _Vitrine({required this.criatura, required this.semMovimento});

  final ConteudoMonstro criatura;
  final bool semMovimento;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final tamanho = (c.maxHeight * 0.78).clamp(80.0, 230.0);
        final monstro = MonstroMontado(
          aparencia: criatura.aparencia,
          sprite: spriteCriatura(criatura.nome),
          tamanho: tamanho,
          semantica: criatura.nome,
          reduzirMovimento: semMovimento,
        );
        return Align(
          alignment: const Alignment(0, 0.55),
          child: semMovimento
              ? monstro
              : monstro
                    .animate(onPlay: (ctl) => ctl.repeat(reverse: true))
                    .moveY(
                      begin: 0,
                      end: -6,
                      duration: Tempos.respiracao ~/ 2,
                      curve: Curves.easeInOut,
                    ),
        );
      },
    );
  }
}

class _BotaoSeta extends StatelessWidget {
  const _BotaoSeta({
    required this.direcao,
    required this.habilitado,
    required this.semantica,
    required this.onTap,
  });

  final DirecaoSeta direcao;
  final bool habilitado;
  final String semantica;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: Tempos.pop,
      opacity: habilitado ? 1 : 0.35,
      child: Chunk(
        matiz: Matizes.navy,
        raio: Raios.pill,
        lip: Lip.sm,
        habilitado: habilitado,
        semantica: semantica,
        padding: const EdgeInsets.all(Espaco.s3),
        onTap: onTap,
        child: Seta(direcao),
      ),
    );
  }
}

class _Atributo extends StatelessWidget {
  const _Atributo({
    required this.icone,
    required this.rotulo,
    required this.valor,
  });

  final NomeIcone icone;
  final String rotulo;
  final int valor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$rotulo $valor',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Espaco.s2,
          vertical: Espaco.s1 + 2,
        ),
        decoration: BoxDecoration(
          color: Papel.hud,
          borderRadius: BorderRadius.circular(Raios.md),
          border: Border.all(
            color: CoresJogo.branco.withValues(alpha: 0.18),
            width: Contornos.sm,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icone(icone, tamanho: 22),
            const SizedBox(width: Espaco.s1),
            Flexible(
              child: TextoContornado(
                '$valor',
                contorno: Matizes.navy.edge,
                tamanho: 18,
                maxLinhas: 1,
              ),
            ),
            const SizedBox(width: Espaco.s1),
            Text(
              rotulo,
              style: const TextStyle(
                fontFamily: Fontes.texto,
                fontWeight: FontWeight.w800,
                fontSize: 11,
                color: Papel.paper4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ficha redonda com o rosto da inicial, para trocar sem deslizar.
class _Ficha extends StatelessWidget {
  const _Ficha({
    required this.criatura,
    required this.selecionada,
    required this.semMovimento,
    required this.onTap,
  });

  final ConteudoMonstro criatura;
  final bool selecionada;
  final bool semMovimento;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final matiz = matizElemento(criatura.elemento);
    final lado = selecionada ? 56.0 : 48.0;
    return Semantics(
      button: true,
      selected: selecionada,
      label:
          'Escolher ${criatura.nome}, elemento '
          '${rotuloElemento(criatura.elemento)}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: semMovimento ? Duration.zero : Tempos.pop,
          curve: Curves.easeOutBack,
          width: lado,
          height: lado,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: selecionada
                  ? [matiz.top, matiz.base]
                  : [Matizes.navy.base, Matizes.navy.shade],
            ),
            border: Border.all(
              color: selecionada ? CoresJogo.branco : Matizes.navy.edge,
              width: Contornos.lg,
            ),
            boxShadow: [
              BoxShadow(
                color: selecionada ? matiz.edge : Matizes.navy.edge,
                offset: const Offset(0, Lip.sm),
              ),
            ],
          ),
          child: ClipOval(
            child: Padding(
              padding: const EdgeInsets.all(Espaco.s1),
              child: MonstroMontado(
                aparencia: criatura.aparencia,
                sprite: spriteCriatura(criatura.nome),
                tamanho: lado - Espaco.s2,
                reduzirMovimento: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
