import 'package:flutter/foundation.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/movimento.dart';
import 'package:masmorra_viva/app/recursos.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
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

/// Tela-cartaz do aplicativo: logo no alto, a arte com as três iniciais no
/// meio e o botão de jogar na zona do polegar (ver `docs/knowledge/estudo-ui.md`).
class TelaInicio extends ConsumerWidget {
  /// Cria a tela inicial.
  const TelaInicio({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final temPartidaSalva = ref.watch(temPartidaSalvaProvider);
    final iaRemota = ref.watch(recursosProvider.select((r) => r.iaRemota));
    final semMovimento = reduzirMovimento(context, ref: ref);

    return Scaffold(
      body: FundoMasmorra(
        child: Stack(
          children: [
            const Positioned.fill(child: _ArteFundo()),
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
                    const SizedBox(height: Espaco.s2),
                    _Logo(semMovimento: semMovimento),
                    const Spacer(),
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
/// já com as três iniciais, e um véu escuro só no rodapé para os botões.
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
            // Telas largas cortam em cima e embaixo: favorece o elenco.
            alignment: const Alignment(0, 0.35),
            filterQuality: FilterQuality.medium,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.8, 1],
                colors: [
                  CoresJogo.noiteBase.withValues(alpha: 0),
                  CoresJogo.noiteBase.withValues(alpha: 0),
                  CoresJogo.noiteBase.withValues(alpha: 0.7),
                ],
              ),
            ),
          ),
        ],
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
      child: TextoContornado(
        'Jogar',
        contorno: Matizes.gold.edge,
        tamanho: 30,
        alinhamento: TextAlign.center,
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
