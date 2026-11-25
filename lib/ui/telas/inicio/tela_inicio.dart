import 'package:flutter/foundation.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/recursos.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/meta_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/ui/jogo/monstro_montado.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/inicio/folha_config.dart';
import 'package:material_ui/material_ui.dart';

/// Indica se existe partida salva para exibir o botão **Continuar** (T5.11).
final temPartidaSalvaProvider = Provider<bool>(
  (ref) => ref.watch(partidaSalvaProvider) != null,
);

/// Tela-cartaz do aplicativo: logo, as três iniciais e o botão de jogar na
/// zona do polegar (ver `docs/knowledge/estudo-ui.md`).
class TelaInicio extends ConsumerWidget {
  /// Cria a tela inicial.
  const TelaInicio({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final temPartidaSalva = ref.watch(temPartidaSalvaProvider);
    final iaRemota = ref.watch(recursosProvider.select((r) => r.iaRemota));
    final recorde = ref.watch(metaProvider.select((m) => m.recorde));
    final semMovimento = reduzirMovimento(context, ref: ref);

    return Scaffold(
      body: FundoMasmorra(
        child: Stack(
          children: [
            const Positioned.fill(child: _ArteFundo()),
            const Positioned.fill(child: _BrilhoPalco()),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Espaco.s4,
                  Espaco.s3,
                  Espaco.s4,
                  Espaco.s5,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (kDebugMode && iaRemota) ...[
                          Chunk(
                            matiz: Matizes.navy,
                            semantica: 'Depuração',
                            onTap: () => irParaDebug(context),
                            child: TextoContornado(
                              'Debug',
                              contorno: Matizes.navy.edge,
                              tamanho: 14,
                            ),
                          ),
                          const SizedBox(width: Espaco.s2),
                        ],
                        Chunk(
                          matiz: Matizes.navy,
                          semantica: 'Configurações',
                          padding: const EdgeInsets.all(Espaco.s3),
                          onTap: () => mostrarFolhaConfig(context),
                          child: const Icone(NomeIcone.engrenagem, tamanho: 24),
                        ),
                      ],
                    ),
                    const Spacer(),
                    _Logo(semMovimento: semMovimento),
                    const Spacer(),
                    Expanded(
                      flex: 5,
                      child: _Elenco(semMovimento: semMovimento),
                    ),
                    const SizedBox(height: Espaco.s4),
                    if (recorde.partidasJogadas > 0) ...[
                      _LinhaRecorde(
                        maiorAndar: recorde.maiorAndar,
                        vitorias: recorde.vitorias,
                      ),
                      const SizedBox(height: Espaco.s3),
                    ],
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 340),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (temPartidaSalva) ...[
                              Chunk(
                                matiz: Matizes.sky,
                                lip: Lip.md,
                                raio: Raios.lg,
                                semantica: 'Continuar',
                                onTap: () {
                                  if (ref
                                      .read(partidaProvider.notifier)
                                      .continuarPartidaSalva()) {
                                    irParaMapa(context);
                                  }
                                },
                                child: TextoContornado(
                                  'Continuar descida',
                                  contorno: Matizes.sky.edge,
                                  tamanho: 19,
                                  alinhamento: TextAlign.center,
                                ),
                              ),
                              const SizedBox(height: Espaco.s3),
                            ],
                            _BotaoJogar(
                              semMovimento: semMovimento,
                              onTap: () => irParaTaverna(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Arte do salão da masmorra (gerada no Gemini, ver `assets/arte/README.md`)
/// com um véu escuro embaixo para o elenco e os botões se destacarem.
class _ArteFundo extends StatelessWidget {
  const _ArteFundo();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/arte/fundo_inicio.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.center,
            filterQuality: FilterQuality.medium,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.55, 1],
                colors: [
                  CoresJogo.noiteBase.withValues(alpha: 0),
                  CoresJogo.noiteBase.withValues(alpha: 0.1),
                  CoresJogo.noiteBase.withValues(alpha: 0.75),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Halo atrás do elenco para dar profundidade ao cartaz.
class _BrilhoPalco extends StatelessWidget {
  const _BrilhoPalco();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, 0.15),
            radius: 0.75,
            colors: [
              Matizes.purple.base.withValues(alpha: 0.45),
              Matizes.purple.base.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.semMovimento});

  final bool semMovimento;

  @override
  Widget build(BuildContext context) {
    final logo = Semantics(
      header: true,
      label: 'Monstrora',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Image.asset(
                'assets/arte/logo.png',
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
            ),
            const SizedBox(height: Espaco.s2),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Espaco.s3,
                vertical: Espaco.s1,
              ),
              decoration: BoxDecoration(
                color: Papel.hud,
                borderRadius: BorderRadius.circular(Raios.pill),
                border: Border.all(
                  color: Matizes.purple.top.withValues(alpha: 0.6),
                  width: Contornos.sm,
                ),
              ),
              child: const Text(
                'Dome monstros. Invente feitiços.',
                style: TextStyle(
                  fontFamily: Fontes.texto,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: CoresJogo.branco,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (semMovimento) return logo;
    return logo
        .animate()
        .fadeIn(duration: Tempos.pop)
        .scale(
          begin: const Offset(0.85, 0.85),
          duration: Tempos.lendario ~/ 3,
          curve: Curves.easeOutBack,
        );
  }
}

/// As três iniciais em cima de um pedestal comum, a do meio à frente.
class _Elenco extends StatelessWidget {
  const _Elenco({required this.semMovimento});

  final bool semMovimento;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // A fileira ocupa ~2,1x a altura do monstro do meio: limita pela
        // largura também, para caber em telas estreitas.
        final alturaCentro = [
          constraints.maxHeight * 0.78,
          constraints.maxWidth / 2.2,
          200.0,
        ].reduce((a, b) => a < b ? a : b).clamp(60.0, 200.0);
        final alturaLado = alturaCentro * 0.72;
        final ordem = [
          criaturasIniciais[1],
          criaturasIniciais[0],
          criaturasIniciais[2],
        ];
        return ExcludeSemantics(
          child: Stack(
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.none,
            children: [
              Positioned(
                bottom: 0,
                child: Container(
                  width: alturaCentro * 2.2,
                  height: alturaCentro * 0.2,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.all(
                      Radius.elliptical(alturaCentro * 1.1, alturaCentro * 0.1),
                    ),
                    color: Matizes.navy.shade.withValues(alpha: 0.75),
                    boxShadow: [
                      BoxShadow(
                        color: Matizes.purple.top.withValues(alpha: 0.45),
                        blurRadius: 24,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < ordem.length; i++)
                      Transform.translate(
                        offset: Offset(
                          i == 0
                              ? alturaLado * 0.22
                              : (i == 2 ? -alturaLado * 0.22 : 0),
                          i == 1 ? alturaCentro * 0.02 : -alturaLado * 0.06,
                        ),
                        child: _entrada(
                          MonstroMontado(
                            aparencia: ordem[i].aparencia,
                            tamanho: i == 1 ? alturaCentro : alturaLado,
                            reduzirMovimento: semMovimento,
                          ),
                          atraso: i == 1 ? 0 : 1 + i,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _entrada(Widget filho, {required int atraso}) {
    if (semMovimento) return filho;
    return filho
        .animate(delay: Tempos.pop * (atraso * 0.5))
        .fadeIn(duration: Tempos.pop)
        .moveY(
          begin: 24,
          end: 0,
          duration: Tempos.pop * 2,
          curve: Curves.easeOutBack,
        );
  }
}

class _LinhaRecorde extends StatelessWidget {
  const _LinhaRecorde({required this.maiorAndar, required this.vitorias});

  final int maiorAndar;
  final int vitorias;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icone(NomeIcone.chefe, tamanho: 20),
        const SizedBox(width: Espaco.s2),
        Text(
          'Recorde: andar $maiorAndar de ${Regras.totalAndares}'
          '${vitorias > 0 ? ' · $vitorias ${vitorias == 1 ? 'vitória' : 'vitórias'}' : ''}',
          style: const TextStyle(
            fontFamily: Fontes.texto,
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: Papel.paper3,
          ),
        ),
      ],
    );
  }
}

/// Botão principal: o único dourado da tela, grande e com brilho que respira.
class _BotaoJogar extends StatelessWidget {
  const _BotaoJogar({required this.semMovimento, required this.onTap});

  final bool semMovimento;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final botao = Chunk(
      matiz: Matizes.gold,
      lip: Lip.lg,
      raio: Raios.xl,
      semantica: 'Jogar',
      padding: const EdgeInsets.symmetric(vertical: Espaco.s4),
      onTap: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icone(NomeIcone.espada, tamanho: 34),
          const SizedBox(width: Espaco.s3),
          TextoContornado('Jogar', contorno: Matizes.gold.edge, tamanho: 30),
        ],
      ),
    );
    if (semMovimento) return botao;
    return botao
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .scaleXY(
          begin: 1,
          end: 1.03,
          duration: Tempos.respiracao ~/ 2,
          curve: Curves.easeInOut,
        );
  }
}
