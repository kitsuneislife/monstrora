import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/musica_rotas.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/servicos/musica.dart';
import 'package:material_ui/material_ui.dart';

/// Widget raiz da aplicação com tema oficial e navegação linear simples.
class MasmorraVivaApp extends ConsumerStatefulWidget {
  /// Cria o app iniciando na [rotaInicial] informada.
  const MasmorraVivaApp({super.key, this.rotaInicial = Rotas.inicio});

  /// Nome da rota exibida ao abrir o aplicativo.
  final String rotaInicial;

  @override
  ConsumerState<MasmorraVivaApp> createState() => _MasmorraVivaAppState();
}

class _MasmorraVivaAppState extends ConsumerState<MasmorraVivaApp> {
  late final ObservadorMusica _observador = ObservadorMusica(
    salaAtual: () => ref.read(partidaProvider)?.salaAtual?.tipo,
    aoMudarTrilha: (trilha) =>
        unawaited(ref.read(musicaProvider).tocar(trilha)),
  );
  late final AppLifecycleListener _ciclo = AppLifecycleListener(
    onShow: () => _primeiroPlano(ativo: true),
    onHide: () => _primeiroPlano(ativo: false),
  );

  void _primeiroPlano({required bool ativo}) {
    unawaited(ref.read(musicaProvider).definirPrimeiroPlano(ativo: ativo));
  }

  @override
  void initState() {
    super.initState();
    _ciclo;
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Monstrora',
      debugShowCheckedModeBanner: false,
      theme: criarTemaMasmorra(),
      initialRoute: widget.rotaInicial,
      onGenerateRoute: gerarRota,
      navigatorObservers: [_observador],
      // A web só libera áudio depois de um gesto. No toque, o navegador
      // conta o gesto no `pointerup` (o `pointerdown` só vale para mouse),
      // então cada soltura libera e retoma a faixa pendente (no-op quando
      // ela já toca).
      builder: (context, child) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerUp: (_) => unawaited(ref.read(musicaProvider).liberar()),
        child: child,
      ),
    );
  }
}
