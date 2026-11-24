import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/recursos.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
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

/// Tela inicial do aplicativo com título, ações principais e configurações.
class TelaInicio extends ConsumerWidget {
  /// Cria a tela inicial.
  const TelaInicio({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final temPartidaSalva = ref.watch(temPartidaSalvaProvider);
    final iaRemota = ref.watch(recursosProvider.select((r) => r.iaRemota));

    return Scaffold(
      body: FundoMasmorra(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(Espaco.s4),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(
                      0.0,
                      constraints.maxHeight - Espaco.s4 * 2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                            child: const Icone(
                              NomeIcone.engrenagem,
                              tamanho: 24,
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: Espaco.s6,
                        ),
                        child: TextoContornado(
                          'Masmorra Viva',
                          contorno: Matizes.gold.edge,
                          tamanho: 44,
                          alinhamento: TextAlign.center,
                        ),
                      ),
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Chunk(
                                matiz: Matizes.gold,
                                lip: Lip.lg,
                                semantica: 'Jogar',
                                onTap: () => irParaTaverna(context),
                                child: TextoContornado(
                                  'Jogar',
                                  contorno: Matizes.gold.edge,
                                  tamanho: 22,
                                  alinhamento: TextAlign.center,
                                ),
                              ),
                              if (temPartidaSalva) ...[
                                const SizedBox(height: Espaco.s3),
                                Chunk(
                                  matiz: Matizes.sky,
                                  lip: Lip.md,
                                  semantica: 'Continuar',
                                  onTap: () {
                                    if (ref
                                        .read(partidaProvider.notifier)
                                        .continuarPartidaSalva()) {
                                      irParaMapa(context);
                                    }
                                  },
                                  child: TextoContornado(
                                    'Continuar',
                                    contorno: Matizes.sky.edge,
                                    tamanho: 20,
                                    alinhamento: TextAlign.center,
                                  ),
                                ),
                              ],
                              const SizedBox(height: Espaco.s4),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
