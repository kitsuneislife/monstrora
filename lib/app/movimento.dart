import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/estado/config_controller.dart';

/// Indica se o app deve reduzir animações neste [context].
///
/// Combina a preferência do sistema (`MediaQuery.maybeDisableAnimationsOf`)
/// com o toggle de configuração do jogador (`configProvider.reduzirMovimento`),
/// aceitando sobrescrita direta via [preferencia].
bool reduzirMovimento(
  BuildContext context, {
  WidgetRef? ref,
  bool? preferencia,
}) {
  final sistema = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  if (sistema) {
    return true;
  }
  return preferencia ?? _lerPreferencia(context, ref);
}

bool _lerPreferencia(BuildContext context, WidgetRef? ref) {
  if (ref != null) {
    return ref.watch(configProvider.select((c) => c.reduzirMovimento));
  }
  try {
    return ProviderScope.containerOf(
      context,
      listen: false,
    ).read(configProvider).reduzirMovimento;
  } catch (_) {
    return false;
  }
}
