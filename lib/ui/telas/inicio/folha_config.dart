import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

/// Abre a folha modal de configurações ligada ao [configProvider].
Future<void> mostrarFolhaConfig(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    barrierColor: Papel.scrim,
    backgroundColor: Papel.paper.withValues(alpha: 0),
    builder: (_) => const FolhaConfig(),
  );
}

/// Folha de configurações de acessibilidade, áudio, vibração e voz do chefe.
class FolhaConfig extends ConsumerWidget {
  /// Cria a folha de configurações.
  const FolhaConfig({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(configProvider);
    final controlador = ref.read(configProvider.notifier);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(Espaco.s4),
        child: SingleChildScrollView(
          child: Painel(
            titulo: 'Configurações',
            matizTitulo: Matizes.navy,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _LinhaToggle(
                  rotulo: 'Reduzir movimento',
                  valor: config.reduzirMovimento,
                  aoAlterar: controlador.definirReduzirMovimento,
                ),
                const SizedBox(height: Espaco.s2),
                _LinhaToggle(
                  rotulo: 'Som',
                  valor: config.som,
                  aoAlterar: controlador.definirSom,
                ),
                const SizedBox(height: Espaco.s2),
                _LinhaToggle(
                  rotulo: 'Música',
                  valor: config.musica,
                  aoAlterar: controlador.definirMusica,
                ),
                const SizedBox(height: Espaco.s2),
                _LinhaToggle(
                  rotulo: 'Vibração',
                  valor: config.vibracao,
                  aoAlterar: controlador.definirVibracao,
                ),
                const SizedBox(height: Espaco.s2),
                _LinhaToggle(
                  rotulo: 'Voz do chefe',
                  valor: config.voz,
                  aoAlterar: controlador.definirVoz,
                ),
                const SizedBox(height: Espaco.s4),
                Chunk(
                  matiz: Matizes.cloud,
                  semantica: 'Fechar configurações',
                  onTap: () => Navigator.of(context).pop(),
                  child: TextoContornado(
                    'Fechar',
                    contorno: Matizes.cloud.edge,
                    tamanho: 16,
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

class _LinhaToggle extends StatelessWidget {
  const _LinhaToggle({
    required this.rotulo,
    required this.valor,
    required this.aoAlterar,
  });

  final String rotulo;
  final bool valor;
  final ValueChanged<bool> aoAlterar;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Espaco.toqueMin),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => aoAlterar(!valor),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Espaco.toqueMin),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    rotulo,
                    style: const TextStyle(
                      fontFamily: Fontes.texto,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: CoresJogo.tinta,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: Espaco.s3),
          Semantics(
            label: rotulo,
            toggled: valor,
            child: Switch(
              value: valor,
              activeTrackColor: Matizes.green.base,
              onChanged: aoAlterar,
            ),
          ),
        ],
      ),
    );
  }
}
