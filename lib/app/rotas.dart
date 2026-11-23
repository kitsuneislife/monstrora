import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/estado/providers_ia.dart';
import 'package:masmorra_viva/game/mapa.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/ia/cliente_llm.dart';
import 'package:masmorra_viva/ia/cliente_openai_compat.dart';
import 'package:masmorra_viva/ia/config_ia.dart';
import 'package:masmorra_viva/ia/spike_ia.dart';
import 'package:masmorra_viva/ui/jogo/revelacao_item.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/telas/bau/tela_bau.dart';
import 'package:masmorra_viva/ui/telas/codex/tela_codex.dart';
import 'package:masmorra_viva/ui/telas/combate/tela_combate.dart';
import 'package:masmorra_viva/ui/telas/debug/vitrine_kit.dart';
import 'package:masmorra_viva/ui/telas/evento/tela_evento.dart';
import 'package:masmorra_viva/ui/telas/fogueira/tela_fogueira.dart';
import 'package:masmorra_viva/ui/telas/inicio/tela_inicio.dart';
import 'package:masmorra_viva/ui/telas/mapa/tela_mapa.dart';
import 'package:masmorra_viva/ui/telas/taverna/tela_taverna.dart';
import 'package:material_ui/material_ui.dart';

/// Nomes oficiais das rotas do aplicativo.
abstract final class Rotas {
  static const String inicio = 'inicio';
  static const String taverna = 'taverna';
  static const String mapa = 'mapa';
  static const String combate = 'combate';
  static const String evento = 'evento';
  static const String bau = 'bau';
  static const String fogueira = 'fogueira';
  static const String fim = 'fim';
  static const String codex = 'codex';
  static const String debug = 'debug';
}

/// Limpa a pilha e abre a tela inicial.
Future<void> irParaInicio(BuildContext context) {
  return Navigator.of(context)
      .pushNamedAndRemoveUntil(Rotas.inicio, (_) => false);
}

/// Navega para a Taverna, opcionalmente limpando a pilha da partida até o Início.
Future<void> irParaTaverna(BuildContext context, {bool limparPilha = false}) {
  if (limparPilha) {
    return Navigator.of(context).pushNamedAndRemoveUntil(
      Rotas.taverna,
      (rota) => rota.settings.name == Rotas.inicio || rota.isFirst,
    );
  }
  return Navigator.of(context).pushNamed(Rotas.taverna);
}

/// Navega para a tela do Mapa.
Future<void> irParaMapa(BuildContext context, {bool substituir = false}) {
  if (substituir) {
    return Navigator.of(context).pushReplacementNamed(Rotas.mapa);
  }
  return Navigator.of(context).pushNamed(Rotas.mapa);
}

/// Navega para a tela correspondente ao [tipo] da sala escolhida.
Future<void> irParaSala(BuildContext context, TipoSala tipo) {
  final rota = switch (tipo) {
    TipoSala.combate || TipoSala.chefe => Rotas.combate,
    TipoSala.evento => Rotas.evento,
    TipoSala.bau => Rotas.bau,
    TipoSala.fogueira => Rotas.fogueira,
  };
  return Navigator.of(context).pushNamed(rota);
}

/// Navega para a tela do Baú com [argumentos] opcionais.
Future<void> irParaBau(
  BuildContext context, {
  Object? argumentos,
  bool substituir = false,
}) {
  if (substituir) {
    return Navigator.of(context)
        .pushReplacementNamed(Rotas.bau, arguments: argumentos);
  }
  return Navigator.of(context).pushNamed(Rotas.bau, arguments: argumentos);
}

/// Navega para a tela de Fim mantendo apenas a base da pilha fora da partida.
Future<void> irParaFim(BuildContext context) {
  return Navigator.of(context).pushNamedAndRemoveUntil(
    Rotas.fim,
    (rota) => rota.settings.name == Rotas.taverna || rota.isFirst,
  );
}

/// Abre a tela do Codex a partir da Taverna.
Future<void> irParaCodex(BuildContext context) {
  return Navigator.of(context).pushNamed(Rotas.codex);
}

/// Abre o painel de depuração apenas quando [kDebugMode] está ativo.
Future<void> irParaDebug(BuildContext context) {
  if (!kDebugMode) {
    return Future<void>.value();
  }
  return Navigator.of(context).pushNamed(Rotas.debug);
}

/// Tenta voltar uma rota na pilha de navegação.
Future<bool> voltar(BuildContext context) {
  return Navigator.of(context).maybePop();
}

/// Argumentos opcionais para abrir a tela do Baú com loot já sorteado ou pronto.
class ArgumentosBau {
  /// Cria argumentos para [TelaBau].
  const ArgumentosBau({
    this.itemSorteado,
    this.itemPronto,
    this.resolverSalaAoSair = true,
  });

  /// Item sorteado em combate ou evento aguardando batismo narrativo.
  final ItemSorteado? itemSorteado;

  /// Item já completo pronto para exibição.
  final Item? itemPronto;

  /// Marca a sala atual como resolvida ao sair do baú quando verdadeiro.
  final bool resolverSalaAoSair;
}

/// Constrói a rota correspondente a [settings] usando `Navigator` simples.
Route<dynamic> gerarRota(RouteSettings settings) {
  final Widget tela = switch (settings.name) {
    Rotas.inicio || '/' || null => const TelaInicio(),
    Rotas.taverna => const TelaTaverna(),
    Rotas.mapa => const TelaMapa(),
    Rotas.combate => const TelaCombate(),
    Rotas.evento => const TelaEvento(),
    Rotas.bau => _construirTelaBau(settings.arguments),
    Rotas.fogueira => const TelaFogueira(),
    Rotas.codex => const TelaCodex(),
    Rotas.fim => _TelaPlaceholder(
      titulo: 'Fim de partida',
      mensagem: 'Em breve',
      acaoTexto: 'Voltar à Taverna',
      aoAcionar: (ctx) => irParaTaverna(ctx, limparPilha: true),
    ),
    Rotas.debug => kDebugMode ? const _TelaDebug() : const TelaInicio(),
    _ => const TelaInicio(),
  };

  return MaterialPageRoute<void>(settings: settings, builder: (_) => tela);
}

Widget _construirTelaBau(Object? argumentos) {
  final args = argumentos is ArgumentosBau ? argumentos : const ArgumentosBau();
  return TelaBau(
    itemSorteado: args.itemSorteado,
    itemPronto: args.itemPronto,
    resolverSalaAoSair: args.resolverSalaAoSair,
  );
}

/// Pede confirmação ao tentar sair de uma tela dentro da partida pelo botão voltar.
class ProtecaoSaidaPartida extends StatelessWidget {
  /// Cria a proteção de saída envolvendo [child].
  const ProtecaoSaidaPartida({
    super.key,
    required this.child,
    this.aoConfirmarSaida,
  });

  /// Conteúdo protegido da tela atual.
  final Widget child;

  /// Ação executada quando o usuário confirma sair da tela atual.
  final VoidCallback? aoConfirmarSaida;

  Future<void> _confirmarSaida(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      barrierColor: Papel.scrim,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Papel.paper,
          title: const Text(
            'Sair da partida?',
            style: TextStyle(
              fontFamily: Fontes.display,
              color: CoresJogo.tinta,
            ),
          ),
          content: const Text(
            'Seu ouro já foi guardado. Deseja sair da tela atual?',
            style: TextStyle(fontFamily: Fontes.texto, color: CoresJogo.tinta),
          ),
          actions: [
            Chunk(
              matiz: Matizes.sky,
              semantica: 'Continuar jogando',
              onTap: () => Navigator.of(dialogContext).pop(false),
              child: TextoContornado(
                'Continuar jogando',
                contorno: Matizes.sky.edge,
                tamanho: 14,
              ),
            ),
            Chunk(
              matiz: Matizes.red,
              semantica: 'Sair',
              onTap: () => Navigator.of(dialogContext).pop(true),
              child: TextoContornado(
                'Sair',
                contorno: Matizes.red.edge,
                tamanho: 14,
              ),
            ),
          ],
        );
      },
    );

    if (confirmar == true && context.mounted) {
      if (aoConfirmarSaida != null) {
        aoConfirmarSaida!();
      } else {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          return;
        }
        unawaited(_confirmarSaida(context));
      },
      child: child,
    );
  }
}

class _TelaPlaceholder extends StatelessWidget {
  const _TelaPlaceholder({
    required this.titulo,
    required this.mensagem,
    this.acaoTexto,
    this.aoAcionar,
  });

  final String titulo;
  final String mensagem;
  final String? acaoTexto;
  final void Function(BuildContext context)? aoAcionar;

  @override
  Widget build(BuildContext context) {
    final podeVoltar = Navigator.of(context).canPop();

    return Scaffold(
      body: FundoMasmorra(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(Espaco.s4),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Painel(
                  titulo: titulo,
                  matizTitulo: Matizes.navy,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        mensagem,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: Fontes.texto,
                          fontSize: 16,
                          color: CoresJogo.tinta,
                        ),
                      ),
                      if (acaoTexto != null && aoAcionar != null) ...[
                        const SizedBox(height: Espaco.s4),
                        Chunk(
                          matiz: Matizes.gold,
                          semantica: acaoTexto,
                          onTap: () => aoAcionar!(context),
                          child: TextoContornado(
                            acaoTexto!,
                            contorno: Matizes.gold.edge,
                            tamanho: 16,
                            alinhamento: TextAlign.center,
                          ),
                        ),
                      ],
                      if (podeVoltar) ...[
                        const SizedBox(height: Espaco.s3),
                        Chunk(
                          matiz: Matizes.navy,
                          semantica: 'Voltar',
                          onTap: () => voltar(context),
                          child: TextoContornado(
                            'Voltar',
                            contorno: Matizes.navy.edge,
                            tamanho: 16,
                            alinhamento: TextAlign.center,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TelaDebug extends ConsumerStatefulWidget {
  const _TelaDebug();

  @override
  ConsumerState<_TelaDebug> createState() => _TelaDebugState();
}

class _TelaDebugState extends ConsumerState<_TelaDebug> {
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

      if (!mounted) {
        return;
      }
      setState(() {
        _resumo = 'Latência: $ms ms · Elemento no enum: $validoTexto';
        _saidaJson = formatado;
      });
    } on TimeoutException {
      if (!mounted) {
        return;
      }
      setState(() {
        _erro = 'Tempo limite excedido (${timeoutIa.inSeconds} s).';
      });
    } on ErroLlm catch (erro) {
      if (!mounted) {
        return;
      }
      setState(() {
        _erro = erro.toString();
      });
    } on FormatException catch (erro) {
      if (!mounted) {
        return;
      }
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
    final controlador = ref.read(partidaProvider.notifier);
    final partida = controlador.novaPartida(
      DateTime.now().millisecondsSinceEpoch,
    );
    final primeiraSala = salasAlcancaveis(partida.mapa, null).first;
    unawaited(controlador.entrarSalaComConteudo(primeiraSala));
    Navigator.of(context).pushNamed(Rotas.combate);
  }

  @override
  Widget build(BuildContext context) {
    final forcarLocal = ref.watch(forcarLocalProvider);
    final logIa = ref.watch(logIaProvider);
    final partida = ref.watch(partidaProvider);
    final podeVoltar = Navigator.of(context).canPop();

    return Scaffold(
      body: FundoMasmorra(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Espaco.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (podeVoltar) ...[
                      Chunk(
                        matiz: Matizes.navy,
                        semantica: 'Voltar',
                        onTap: () => voltar(context),
                        child: TextoContornado(
                          'Voltar',
                          contorno: Matizes.navy.edge,
                          tamanho: 15,
                        ),
                      ),
                      const SizedBox(width: Espaco.s3),
                    ],
                    Expanded(
                      child: TextoContornado(
                        'Depuração',
                        contorno: Matizes.navy.edge,
                        tamanho: 24,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Espaco.s4),
                Painel(
                  titulo: 'Ferramentas',
                  matizTitulo: Matizes.navy,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Chunk(
                        matiz: Matizes.sky,
                        semantica: 'Vitrine do kit',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const VitrineKit(),
                          ),
                        ),
                        child: TextoContornado(
                          'Vitrine do kit',
                          contorno: Matizes.sky.edge,
                          tamanho: 16,
                          alinhamento: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: Espaco.s3),
                      Chunk(
                        matiz: Matizes.red,
                        semantica: 'Combate v0 (debug)',
                        onTap: () => _abrirCombateDebug(context),
                        child: TextoContornado(
                          'Combate v0 (debug)',
                          contorno: Matizes.red.edge,
                          tamanho: 16,
                          alinhamento: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: Espaco.s3),
                      Chunk(
                        matiz: Matizes.orange,
                        semantica: 'Revelação por raridade (debug)',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const _TelaDebugRevelacao(),
                          ),
                        ),
                        child: TextoContornado(
                          'Revelação por raridade (debug)',
                          contorno: Matizes.orange.edge,
                          tamanho: 16,
                          alinhamento: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: Espaco.s3),
                      Chunk(
                        matiz: Matizes.purple,
                        habilitado: !_carregando && ConfigIa.atual.temConfig,
                        semantica: 'Testar IA',
                        onTap: _executarSpike,
                        child: TextoContornado(
                          _carregando ? 'Consultando IA…' : 'Testar IA',
                          contorno: (!_carregando && ConfigIa.atual.temConfig)
                              ? Matizes.purple.edge
                              : Matizes.desabilitado.edge,
                          tamanho: 16,
                          alinhamento: TextAlign.center,
                        ),
                      ),
                      if (!ConfigIa.atual.temConfig) ...[
                        const SizedBox(height: Espaco.s2),
                        const Text(
                          'Configure config/ia.local.json com --dart-define-from-file para testar.',
                          style: TextStyle(fontSize: 13, color: Papel.tinta2),
                        ),
                      ],
                      if (_resumo != null) ...[
                        const SizedBox(height: Espaco.s3),
                        Text(_resumo!),
                      ],
                      if (_saidaJson != null) ...[
                        const SizedBox(height: Espaco.s2),
                        SelectableText(_saidaJson!),
                      ],
                      if (_erro != null) ...[
                        const SizedBox(height: Espaco.s2),
                        SelectableText(_erro!),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: Espaco.s4),
                Painel(
                  titulo: 'IA e partida',
                  matizTitulo: Matizes.purple,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: Espaco.toqueMin,
                        ),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Forçar fonte local',
                                style: TextStyle(fontSize: 15),
                              ),
                            ),
                            Switch(
                              value: forcarLocal,
                              activeTrackColor: Matizes.purple.base,
                              onChanged: (valor) => ref
                                  .read(forcarLocalProvider.notifier)
                                  .definir(valor),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Espaco.s2),
                      Text(
                        'Semente ativa: ${partida?.semente ?? 'nenhuma'}',
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: Espaco.s1),
                      Text(
                        'Chamadas IA: ${logIa.entradas.length} · '
                        'Mediana: ${logIa.medianaMs.toStringAsFixed(0)} ms · '
                        'p95: ${logIa.p95Ms.toStringAsFixed(0)} ms',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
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

class _TelaDebugRevelacao extends StatefulWidget {
  const _TelaDebugRevelacao();

  @override
  State<_TelaDebugRevelacao> createState() => _TelaDebugRevelacaoState();
}

class _TelaDebugRevelacaoState extends State<_TelaDebugRevelacao> {
  Raridade _raridade = Raridade.comum;
  int _disparo = 0;

  void _disparar(Raridade raridade) {
    setState(() {
      _raridade = raridade;
      _disparo++;
    });
  }

  ItemCard _cartaoExemplo(Raridade raridade) {
    return switch (raridade) {
      Raridade.comum => const ItemCard(
        nome: 'Adaga Enferrujada',
        raridade: Raridade.comum,
        slot: 'Arma',
        bonus: '+1 ATQ',
        descricao: 'Lâmina simples deixada por um aventureiro apressado.',
        icone: NomeIcone.adaga,
      ),
      Raridade.incomum => const ItemCard(
        nome: 'Escudo de Carvalho',
        raridade: Raridade.incomum,
        slot: 'Armadura',
        bonus: '+3 DEF',
        descricao: 'Madeira reforçada com aros de ferro.',
        icone: NomeIcone.escudo,
      ),
      Raridade.raro => const ItemCard(
        nome: 'Anel da Maré',
        raridade: Raridade.raro,
        slot: 'Amuleto',
        bonus: '+8 PV',
        descricao: 'Brilha com o frio calmo das cavernas submersas.',
        icone: NomeIcone.anel,
      ),
      Raridade.epico => const ItemCard(
        nome: 'Cajado das Sombras',
        raridade: Raridade.epico,
        slot: 'Arma',
        bonus: '+6 ATQ',
        efeito: 'Congela ao atacar',
        descricao: 'Sussurra feitiços antigos antes mesmo do toque.',
        icone: NomeIcone.cajado,
      ),
      Raridade.lendario => const ItemCard(
        nome: 'Presa Solar',
        raridade: Raridade.lendario,
        slot: 'Arma',
        bonus: '+9 ATQ',
        efeito: 'Queima ao atacar',
        descricao: 'Forjada no coração de uma estrela caída na masmorra.',
        icone: NomeIcone.espada,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FundoMasmorra(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Espaco.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Chunk(
                      matiz: Matizes.navy,
                      semantica: 'Voltar',
                      onTap: () => voltar(context),
                      child: TextoContornado(
                        'Voltar',
                        contorno: Matizes.navy.edge,
                        tamanho: 15,
                      ),
                    ),
                    const SizedBox(width: Espaco.s3),
                    Expanded(
                      child: TextoContornado(
                        'Revelação por raridade',
                        contorno: Matizes.gold.edge,
                        tamanho: 22,
                        maxLinhas: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Espaco.s4),
                Wrap(
                  spacing: Espaco.s2,
                  runSpacing: Espaco.s2,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final raridade in Raridade.values)
                      Chunk(
                        matiz: corDaRaridade(raridade).matiz,
                        semantica: 'Disparar ${corDaRaridade(raridade).rotulo}',
                        onTap: () => _disparar(raridade),
                        child: TextoContornado(
                          corDaRaridade(raridade).rotulo,
                          contorno: corDaRaridade(raridade).edge,
                          tamanho: 15,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Espaco.s6),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: RevelacaoItem(
                      key: ValueKey('${_raridade.name}-$_disparo'),
                      raridade: _raridade,
                      filho: _cartaoExemplo(_raridade),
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
