import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/ui/telas/combate/tela_combate.dart';
import 'package:material_ui/material_ui.dart';

import 'ia/cliente_llm.dart';
import 'ia/cliente_openai_compat.dart';
import 'ia/config_ia.dart';
import 'ia/spike_ia.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final fallbackJson = await rootBundle.loadString('assets/fallback.json');
  runApp(
    ProviderScope(
      overrides: [fallbackJsonInicialProvider.overrideWithValue(fallbackJson)],
      child: const MasmorraVivaApp(),
    ),
  );
}

class MasmorraVivaApp extends StatelessWidget {
  const MasmorraVivaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'Masmorra Viva', home: _TelaInicial());
  }
}

class _TelaInicial extends StatefulWidget {
  const _TelaInicial();

  @override
  State<_TelaInicial> createState() => _TelaInicialState();
}

class _TelaInicialState extends State<_TelaInicial> {
  bool _carregando = false;
  String? _resumo;
  String? _saidaJson;
  String? _erro;

  Future<void> _executarSpike() async {
    setState(() {
      _carregando = true;
      _resumo = null;
      _saidaJson = null;
      _erro = null;
    });

    final client = http.Client();
    try {
      final adaptador = ClienteOpenAiCompat(
        config: ConfigIa.atual,
        client: client,
      );
      final resultado = await executarSpikeIa(adaptador).timeout(timeoutIa);
      final formatado = const JsonEncoder.withIndent('  ')
          .convert(resultado.dados);
      final ms = resultado.latencia.inMilliseconds;
      final validoTexto = resultado.elementoValido ? 'sim' : 'não';

      debugPrint(
        'Spike IA ($ms ms, elemento válido: $validoTexto): '
        '${resultado.jsonBruto}',
      );

      if (!mounted) return;
      setState(() {
        _resumo = 'Latência: $ms ms · Elemento no enum: $validoTexto';
        _saidaJson = formatado;
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _erro = 'Tempo limite excedido (${timeoutIa.inSeconds} s).';
      });
    } on ErroLlm catch (erro) {
      if (!mounted) return;
      setState(() {
        _erro = erro.toString();
      });
    } on FormatException catch (erro) {
      if (!mounted) return;
      setState(() {
        _erro = 'JSON inválido retornado pelo modelo: ${erro.message}';
      });
    } finally {
      client.close();
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  void _abrirCombateDebug(BuildContext context) {
    final container = ProviderScope.containerOf(context, listen: false);
    final controlador = container.read(partidaProvider.notifier);
    final partida = controlador.novaPartida(
      DateTime.now().millisecondsSinceEpoch,
    );
    final primeiraSala = salasAlcancaveis(partida.mapa, null).first;
    unawaited(controlador.entrarSalaComConteudo(primeiraSala));
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const TelaCombate()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text('Masmorra Viva'),
              if (kDebugMode) ...<Widget>[
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: (!_carregando && ConfigIa.atual.temConfig)
                      ? _executarSpike
                      : null,
                  child: Text(_carregando ? 'Consultando IA…' : 'Testar IA'),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => _abrirCombateDebug(context),
                  child: const Text('Combate v0 (debug)'),
                ),
                if (!ConfigIa.atual.temConfig) ...<Widget>[
                  const SizedBox(height: 8),
                  const Text(
                    'Configure config/ia.local.json com --dart-define-from-file para testar.',
                    textAlign: TextAlign.center,
                  ),
                ],
                if (_resumo != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(_resumo!, textAlign: TextAlign.center),
                ],
                if (_saidaJson != null) ...<Widget>[
                  const SizedBox(height: 8),
                  SelectableText(_saidaJson!),
                ],
                if (_erro != null) ...<Widget>[
                  const SizedBox(height: 8),
                  SelectableText(_erro!),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
