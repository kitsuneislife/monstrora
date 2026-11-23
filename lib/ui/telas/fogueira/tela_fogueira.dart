import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/ui/jogo/hud.dart';
import 'package:masmorra_viva/ui/kit/barra_status.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

/// Tela da sala de fogueira onde o herói descansa e recupera vida.
class TelaFogueira extends ConsumerStatefulWidget {
  /// Cria a tela de fogueira conectada ao [partidaProvider].
  const TelaFogueira({super.key});

  @override
  ConsumerState<TelaFogueira> createState() => _TelaFogueiraState();
}

class _TelaFogueiraState extends ConsumerState<TelaFogueira>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cintilarController;
  late final Animation<double> _escala;
  late final Animation<double> _opacidade;
  bool _animacoesDesabilitadas = false;
  int _curado = 0;

  @override
  void initState() {
    super.initState();
    _cintilarController = AnimationController(
      vsync: this,
      duration: Tempos.brilho,
    );
    _escala = Tween<double>(begin: 0.96, end: 1.06).animate(
      CurvedAnimation(parent: _cintilarController, curve: Curves.easeInOut),
    );
    _opacidade = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _cintilarController, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final partida = ref.read(partidaProvider);
      if (partida == null || partida.terminada) {
        return;
      }
      final curado = ref.read(partidaProvider.notifier).descansar();
      setState(() {
        _curado = curado;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animacoesDesabilitadas =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _sincronizarCintilar();
  }

  void _sincronizarCintilar() {
    final reduzir = ref.read(configProvider).reduzirMovimento;
    if (reduzir || _animacoesDesabilitadas) {
      _cintilarController.stop();
      _cintilarController.value = 1.0;
    } else if (!_cintilarController.isAnimating) {
      _cintilarController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _cintilarController.dispose();
    super.dispose();
  }

  void _continuar() {
    ref.read(partidaProvider.notifier).resolverSala();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final partida = ref.watch(partidaProvider);
    final config = ref.watch(configProvider);
    final desativarAnimacao =
        config.reduzirMovimento || _animacoesDesabilitadas;

    if (desativarAnimacao && _cintilarController.isAnimating) {
      _cintilarController.stop();
      _cintilarController.value = 1.0;
    } else if (!desativarAnimacao && !_cintilarController.isAnimating) {
      _cintilarController.repeat(reverse: true);
    }

    if (partida == null) {
      return const Scaffold(body: FundoMasmorra());
    }

    final heroi = partida.heroi;

    return ProtecaoSaidaPartida(
      aoConfirmarSaida: () => irParaTaverna(context, limparPilha: true),
      child: Scaffold(
        body: FundoMasmorra(
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const HudPartida(mostrarMochila: false),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Espaco.s4),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: Espaco.s4),
                            Center(
                              child: AnimatedBuilder(
                                animation: _cintilarController,
                                builder: (context, child) {
                                  final escala = desativarAnimacao
                                      ? 1.0
                                      : _escala.value;
                                  final opacidade = desativarAnimacao
                                      ? 1.0
                                      : _opacidade.value;
                                  return Opacity(
                                    opacity: opacidade,
                                    child: Transform.scale(
                                      scale: escala,
                                      child: child,
                                    ),
                                  );
                                },
                                child: const Icone(
                                  NomeIcone.fogueira,
                                  tamanho: 96,
                                  semantica: 'Fogueira',
                                ),
                              ),
                            ),
                            const SizedBox(height: Espaco.s4),
                            TextoContornado(
                              'Você descansa',
                              contorno: Matizes.green.edge,
                              tamanho: 28,
                              alinhamento: TextAlign.center,
                            ),
                            const SizedBox(height: Espaco.s4),
                            Painel(
                              titulo: 'Fogueira',
                              matizTitulo: Matizes.green,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  BarraStatus(
                                    valor: heroi.pv,
                                    maximo: heroi.pvMax,
                                    matiz: Matizes.green,
                                    rotulo: 'Sua vida',
                                  ),
                                  const SizedBox(height: Espaco.s3),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Selo(
                                      _curado > 0
                                          ? '+$_curado de vida'
                                          : 'Vida cheia',
                                      matiz: Matizes.green,
                                    ),
                                  ),
                                  const SizedBox(height: Espaco.s4),
                                  Chunk(
                                    matiz: Matizes.green,
                                    semantica: 'Continuar',
                                    onTap: _continuar,
                                    child: TextoContornado(
                                      'Continuar',
                                      contorno: Matizes.green.edge,
                                      tamanho: 18,
                                      alinhamento: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
