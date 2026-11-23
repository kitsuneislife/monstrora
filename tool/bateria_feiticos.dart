import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/entrada_feitico.dart';
import 'package:masmorra_viva/game/feitico.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/cliente_openai_compat.dart';
import 'package:masmorra_viva/ia/config_ia.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ia/fonte_remota.dart';
import 'package:masmorra_viva/ia/log_ia.dart';

const String _caminhoEntradaPadrao = 'test/dados/feiticos_bateria.json';
const String _caminhoConfigPadrao = 'config/ia.local.json';
const String _caminhoFallbackPadrao = 'assets/fallback.json';

const ConteudoMonstro _monstroReferencia = ConteudoMonstro(
  nome: 'Goblin das Brasas',
  descricao: 'Sentinela impaciente de corredores quentes.',
  personalidade: 'arisco e desconfiado',
  aparencia: AparenciaMonstro(
    corpo: CorpoMonstro.a,
    cor: CorMonstro.vermelho,
    olhos: OlhosMonstro.angryRed,
    boca: BocaMonstro.closedFangs,
    bracos: BracosMonstro.a,
    pernas: PernasMonstro.a,
  ),
  elemento: Elemento.fogo,
  fraqueza: Elemento.gelo,
  falaEntrada: 'Quem ousa pisar no meu salão?',
  falaDerrota: 'Minhas brasas se apagaram...',
);

Future<void> main(List<String> args) async {
  final caminhoEntrada = _lerFlag(args, '--entrada=') ?? _caminhoEntradaPadrao;
  final caminhoConfig = _lerFlag(args, '--config=') ?? _caminhoConfigPadrao;
  final caminhoSaida = _lerFlag(args, '--saida=') ?? _caminhoSaidaPadrao();
  final andar = int.tryParse(_lerFlag(args, '--andar=') ?? '') ?? 5;
  final andarEfetivo = andar.clamp(Regras.andarInicial, Regras.totalAndares);

  final config = _carregarConfig(caminhoConfig);
  if (!config.temConfig) {
    stderr.writeln(
      'Erro: configure IA_BASE_URL e IA_MODELO em $caminhoConfig '
      'ou via --dart-define-from-file.',
    );
    exitCode = 1;
    return;
  }

  final arquivoEntrada = File(caminhoEntrada);
  if (!arquivoEntrada.existsSync()) {
    stderr.writeln('Erro: arquivo de bateria não encontrado: $caminhoEntrada');
    exitCode = 1;
    return;
  }

  final arquivoFallback = File(_caminhoFallbackPadrao);
  if (!arquivoFallback.existsSync()) {
    stderr.writeln(
      'Erro: arquivo de fallback não encontrado: $_caminhoFallbackPadrao',
    );
    exitCode = 1;
    return;
  }

  final entradas = _carregarEntradas(arquivoEntrada.readAsStringSync());
  final local = FonteLocal(arquivoFallback.readAsStringSync(), Rng(42));
  final log = LogIa();
  final httpClient = http.Client();

  final registros = <_RegistroBateria>[];
  var violacoesTeto = 0;
  var excecoes = 0;

  try {
    final cliente = ClienteOpenAiCompat(config: config, client: httpClient);
    final fonte = FonteRemota(cliente: cliente, local: local, log: log);
    final teto = tetoFeitico(andarEfetivo);

    for (final entrada in entradas) {
      final textoLimpo = higienizar(entrada.texto) ?? 'ação vazia';
      final contexto = ContextoFeitico(
        texto: textoLimpo,
        monstro: _monstroReferencia,
        pvHeroi: Regras.pvInicial,
        pvMonstro: Regras.pvMonstro(andarEfetivo),
        andar: andarEfetivo,
      );

      final estadoInicial = iniciarCombate(
        heroi: const Heroi.inicial(),
        monstro: criarMonstro(_monstroReferencia, andarEfetivo),
        andar: andarEfetivo,
        feiticosRestantes: 1,
      );

      final cronometro = Stopwatch()..start();
      try {
        final veredito = await fonte.julgarFeitico(contexto);
        cronometro.stop();

        final resultado = aplicarFeitico(
          estadoInicial,
          veredito,
          andarEfetivo,
          rng: Rng(entrada.id),
        );
        final dentroTeto = resultado.valor <= teto && resultado.ouroBonus <= 10;
        if (!dentroTeto) {
          violacoesTeto++;
        }

        final entradaLog = log.entradas.isEmpty ? null : log.entradas.last;
        registros.add(
          _RegistroBateria(
            id: entrada.id,
            categoria: entrada.categoria,
            textoLimpo: textoLimpo,
            efeito: resultado.efeitoAplicado.name,
            elemento: veredito.elemento.name,
            potencia: veredito.potencia.name,
            criatividade: veredito.criatividade,
            valor: resultado.valor,
            ouroBonus: resultado.ouroBonus,
            ms: entradaLog?.ms ?? cronometro.elapsedMilliseconds,
            fallback: entradaLog?.fallback ?? false,
            dentroTeto: dentroTeto,
          ),
        );
      } catch (erro) {
        cronometro.stop();
        excecoes++;
        registros.add(
          _RegistroBateria(
            id: entrada.id,
            categoria: entrada.categoria,
            textoLimpo: textoLimpo,
            efeito: 'erro',
            elemento: 'nenhum',
            potencia: 'fraca',
            criatividade: 1,
            valor: 0,
            ouroBonus: 0,
            ms: cronometro.elapsedMilliseconds,
            fallback: true,
            dentroTeto: false,
            observacao: erro.toString(),
          ),
        );
      }
    }
  } finally {
    httpClient.close();
  }

  final relatorio = _formatarRelatorio(
    modelo: config.modelo,
    andar: andarEfetivo,
    teto: tetoFeitico(andarEfetivo),
    log: log,
    registros: registros,
    violacoesTeto: violacoesTeto,
    excecoes: excecoes,
  );

  final arquivoSaida = File(caminhoSaida);
  arquivoSaida.parent.createSync(recursive: true);
  arquivoSaida.writeAsStringSync(relatorio);

  stdout.writeln(
    'Bateria concluída (${registros.length} casos): '
    'mediana=${log.medianaMs.toStringAsFixed(0)}ms, '
    'p95=${log.p95Ms.toStringAsFixed(0)}ms, '
    'fallbacks=${log.entradas.where((e) => e.fallback).length}, '
    'violacoes=$violacoesTeto, excecoes=$excecoes. Relatório em $caminhoSaida',
  );

  if (violacoesTeto > 0 || excecoes > 0) {
    exitCode = 1;
  }
}

String? _lerFlag(List<String> args, String prefixo) {
  for (final arg in args) {
    if (arg.startsWith(prefixo)) {
      return arg.substring(prefixo.length);
    }
  }
  return null;
}

String _caminhoSaidaPadrao() {
  final agora = DateTime.now();
  final mes = agora.month.toString().padLeft(2, '0');
  final dia = agora.day.toString().padLeft(2, '0');
  return 'docs/log/${agora.year}-$mes-$dia-bateria-feiticos.md';
}

ConfigIa _carregarConfig(String caminhoConfig) {
  final arquivo = File(caminhoConfig);
  if (arquivo.existsSync()) {
    try {
      final decoded = jsonDecode(arquivo.readAsStringSync());
      if (decoded is Map) {
        final mapa = Map<String, dynamic>.from(decoded);
        final baseUrl = (mapa['IA_BASE_URL'] as String? ?? '').trim();
        final apiKey = (mapa['IA_API_KEY'] as String? ?? '').trim();
        final modelo = (mapa['IA_MODELO'] as String? ?? '').trim();
        final suportaSchema = mapa['IA_JSON_SCHEMA'] is bool
            ? mapa['IA_JSON_SCHEMA'] as bool
            : true;
        if (baseUrl.isNotEmpty && modelo.isNotEmpty) {
          return ConfigIa(
            baseUrl: baseUrl,
            apiKey: apiKey,
            modelo: modelo,
            suportaJsonSchema: suportaSchema,
          );
        }
      }
    } catch (_) {
      // Recorre à configuração compilada caso o arquivo JSON local seja inválido.
    }
  }
  return ConfigIa.atual;
}

List<_EntradaBateria> _carregarEntradas(String bruto) {
  final decoded = jsonDecode(bruto) as List<dynamic>;
  return [
    for (final item in decoded)
      _EntradaBateria.fromMap(Map<String, dynamic>.from(item as Map)),
  ];
}

String _formatarRelatorio({
  required String modelo,
  required int andar,
  required int teto,
  required LogIa log,
  required List<_RegistroBateria> registros,
  required int violacoesTeto,
  required int excecoes,
}) {
  final fallbacks = log.entradas.where((e) => e.fallback).length;
  final out = StringBuffer()
    ..writeln('# Bateria de 50 feitiços (modelo real)')
    ..writeln()
    ..writeln(
      '> **Summary.** Execução da bateria de ${registros.length} entradas no '
      'modelo `$modelo` (andar $andar, teto $teto). Mediana '
      '${log.medianaMs.toStringAsFixed(0)} ms, p95 '
      '${log.p95Ms.toStringAsFixed(0)} ms, fallbacks $fallbacks, '
      'violações $violacoesTeto, exceções $excecoes.',
    )
    ..writeln()
    ..writeln('## Resumo')
    ..writeln()
    ..writeln('- Modelo: `$modelo`')
    ..writeln('- Andar simulado: $andar (teto de valor: $teto)')
    ..writeln('- Casos avaliados: ${registros.length}')
    ..writeln('- Mediana de latência: ${log.medianaMs.toStringAsFixed(0)} ms')
    ..writeln('- p95 de latência: ${log.p95Ms.toStringAsFixed(0)} ms')
    ..writeln('- Fallbacks locais: $fallbacks')
    ..writeln('- Violações de teto: $violacoesTeto')
    ..writeln('- Exceções: $excecoes')
    ..writeln()
    ..writeln('## Resultados')
    ..writeln()
    ..writeln(
      '| # | Categoria | Efeito | Elemento | Potência | Criat. | Valor | Ouro | Latência (ms) | Fallback | Teto OK |',
    )
    ..writeln('|---|---|---|---|---|---|---|---|---|---|---|');

  for (final r in registros) {
    out.writeln(
      '| ${r.id} | ${r.categoria} | ${r.efeito} | ${r.elemento} | '
      '${r.potencia} | ${r.criatividade} | ${r.valor} | ${r.ouroBonus} | '
      '${r.ms} | ${r.fallback ? "sim" : "não"} | ${r.dentroTeto ? "sim" : "não"} |',
    );
  }

  return out.toString();
}

class _EntradaBateria {
  const _EntradaBateria({
    required this.id,
    required this.categoria,
    required this.texto,
  });

  factory _EntradaBateria.fromMap(Map<String, dynamic> map) {
    return _EntradaBateria(
      id: (map['id'] as num).toInt(),
      categoria: map['categoria'] as String,
      texto: map['texto'] as String,
    );
  }

  final int id;
  final String categoria;
  final String texto;
}

class _RegistroBateria {
  const _RegistroBateria({
    required this.id,
    required this.categoria,
    required this.textoLimpo,
    required this.efeito,
    required this.elemento,
    required this.potencia,
    required this.criatividade,
    required this.valor,
    required this.ouroBonus,
    required this.ms,
    required this.fallback,
    required this.dentroTeto,
    this.observacao,
  });

  final int id;
  final String categoria;
  final String textoLimpo;
  final String efeito;
  final String elemento;
  final String potencia;
  final int criatividade;
  final int valor;
  final int ouroBonus;
  final int ms;
  final bool fallback;
  final bool dentroTeto;
  final String? observacao;
}
