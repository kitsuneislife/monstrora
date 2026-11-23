import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/app/rotas.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/estado/config_controller.dart';
import 'package:masmorra_viva/estado/partida_controller.dart';
import 'package:masmorra_viva/game/evento.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/ui/jogo/hud.dart';
import 'package:masmorra_viva/ui/jogo/texto_maquina.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

/// Tela de encontro narrativo com 3 escolhas e selos de consequência.
class TelaEvento extends ConsumerStatefulWidget {
  /// Cria a tela de evento conectada ao [partidaProvider].
  const TelaEvento({super.key});

  @override
  ConsumerState<TelaEvento> createState() => _TelaEventoState();
}

class _TelaEventoState extends ConsumerState<TelaEvento> {
  OpcaoEvento? _opcaoEscolhida;
  ResultadoEvento? _resultado;

  void _escolher(int indice, OpcaoEvento opcao) {
    if (_resultado != null) {
      return;
    }
    final resultado = ref.read(partidaProvider.notifier).escolherOpcao(indice);
    setState(() {
      _opcaoEscolhida = opcao;
      _resultado = resultado;
    });
  }

  void _continuar() {
    final partida = ref.read(partidaProvider);
    if (partida == null || partida.heroi.pv <= 0 || partida.terminada) {
      irParaFim(context);
      return;
    }
    final itemSorteado = _resultado?.itemSorteado;
    if (itemSorteado != null) {
      irParaBau(
        context,
        argumentos: ArgumentosBau(
          itemSorteado: itemSorteado,
          resolverSalaAoSair: true,
        ),
        substituir: true,
      );
      return;
    }
    ref.read(partidaProvider.notifier).resolverSala();
    Navigator.of(context).pop();
  }

  List<Widget> _selosResultado(ResultadoEvento resultado) {
    final selos = <Widget>[
      if (resultado.deltaOuro > 0)
        Selo('+${resultado.deltaOuro} de ouro', matiz: Matizes.gold),
      if (resultado.deltaPv > 0)
        Selo('+${resultado.deltaPv} de vida', matiz: Matizes.green),
      if (resultado.deltaPv < 0)
        Selo('−${resultado.deltaPv.abs()} de vida', matiz: Matizes.red),
      if (resultado.deltaAtq < 0)
        Selo('−${resultado.deltaAtq.abs()} ATQ', matiz: Matizes.red),
      if (resultado.deltaDef < 0)
        Selo('−${resultado.deltaDef.abs()} DEF', matiz: Matizes.red),
      if (resultado.itemSorteado != null)
        const Selo('Item encontrado', matiz: Matizes.orange),
    ];

    if (selos.isEmpty) {
      return const [Selo('Sem efeito', matiz: Matizes.cloud)];
    }
    return selos;
  }

  @override
  Widget build(BuildContext context) {
    final partida = ref.watch(partidaProvider);
    final config = ref.watch(configProvider);
    final evento = partida?.salaAtual?.evento;

    if (partida == null || evento == null) {
      return Scaffold(
        body: FundoMasmorra(
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(Espaco.s4),
                child: Painel(
                  titulo: 'Evento',
                  matizTitulo: Matizes.purple,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Nenhum evento ativo nesta sala.'),
                      const SizedBox(height: Espaco.s4),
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
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final resultado = _resultado;
    final opcaoEscolhida = _opcaoEscolhida;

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
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Painel(
                          titulo: evento.titulo,
                          matizTitulo: Matizes.purple,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (resultado == null ||
                                  opcaoEscolhida == null) ...[
                                Text(
                                  evento.texto,
                                  style: const TextStyle(
                                    fontFamily: Fontes.texto,
                                    fontSize: 16,
                                    height: 1.4,
                                    color: CoresJogo.tinta,
                                  ),
                                ),
                                const SizedBox(height: Espaco.s5),
                                for (
                                  var i = 0;
                                  i < evento.opcoes.length;
                                  i++
                                ) ...[
                                  if (i > 0) const SizedBox(height: Espaco.s3),
                                  Chunk(
                                    matiz: Matizes.purple,
                                    semantica: evento.opcoes[i].rotulo,
                                    onTap: () => _escolher(i, evento.opcoes[i]),
                                    child: TextoContornado(
                                      evento.opcoes[i].rotulo,
                                      contorno: Matizes.purple.edge,
                                      tamanho: 16,
                                      alinhamento: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ] else ...[
                                TextoMaquina(
                                  opcaoEscolhida.resultado,
                                  intervaloPorLetra: config.reduzirMovimento
                                      ? Duration.zero
                                      : Tempos.letra,
                                  estilo: const TextStyle(
                                    fontFamily: Fontes.texto,
                                    fontSize: 16,
                                    height: 1.4,
                                    color: CoresJogo.tinta,
                                  ),
                                ),
                                const SizedBox(height: Espaco.s4),
                                Wrap(
                                  spacing: Espaco.s2,
                                  runSpacing: Espaco.s2,
                                  children: _selosResultado(resultado),
                                ),
                                const SizedBox(height: Espaco.s5),
                                Chunk(
                                  matiz: Matizes.gold,
                                  semantica: 'Continuar',
                                  onTap: _continuar,
                                  child: TextoContornado(
                                    'Continuar',
                                    contorno: Matizes.gold.edge,
                                    tamanho: 18,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
