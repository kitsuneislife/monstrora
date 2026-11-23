import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/game/entrada_feitico.dart';
import 'package:masmorra_viva/game/feitico.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

/// Sugestões padrão usadas se `assets/sugestoes.json` falhar ou vier vazio.
const List<String> sugestoesPadraoFeitico = [
  'Bola de queijo derretido flamejante',
  'Chuva de chinelos voadores',
  'Escudo de gelatina saltitante',
];

/// Decodifica a lista de sugestões de um JSON bruto, ignorando entradas vazias.
List<String> parsearSugestoesJson(String bruto) {
  try {
    final decoded = jsonDecode(bruto);
    if (decoded is! List) {
      return const [];
    }
    final vistas = <String>{};
    final resultado = <String>[];
    for (final item in decoded) {
      if (item is String) {
        final texto = item.trim();
        if (texto.isNotEmpty && vistas.add(texto)) {
          resultado.add(texto);
        }
      }
    }
    return List<String>.unmodifiable(resultado);
  } catch (_) {
    return const [];
  }
}

/// Sorteia até [quantidade] sugestões distintas de [catalogo] usando [rng].
List<String> sortearSugestoes(
  List<String> catalogo,
  Rng rng, {
  int quantidade = 3,
}) {
  if (quantidade <= 0) {
    return const [];
  }
  final origem = catalogo.isEmpty ? sugestoesPadraoFeitico : catalogo;
  final disponiveis = origem.toSet().toList();
  final sorteadas = <String>[];
  final limite = math.min(quantidade, disponiveis.length);
  for (var i = 0; i < limite; i++) {
    final indice = rng.inteiro(0, disponiveis.length - 1);
    sorteadas.add(disponiveis.removeAt(indice));
  }
  return List<String>.unmodifiable(sorteadas);
}

/// Carrega o catálogo de sugestões em `assets/sugestoes.json` com fallback seguro.
Future<List<String>> carregarSugestoesFeitico({AssetBundle? bundle}) async {
  try {
    final bruto = await (bundle ?? rootBundle).loadString(
      'assets/sugestoes.json',
    );
    final lista = parsearSugestoesJson(bruto);
    return lista.isEmpty ? sugestoesPadraoFeitico : lista;
  } catch (_) {
    return sugestoesPadraoFeitico;
  }
}

/// Abre a folha modal roxa de Feitiço Livre e devolve o [ResultadoFeitico], se lançado.
Future<ResultadoFeitico?> mostrarFolhaFeitico(
  BuildContext context, {
  required int feiticoAtual,
  required int totalFeiticos,
  required List<String> sugestoes,
  required FutureOr<ResultadoFeitico?> Function(String textoHigienizado)
  onLancar,
  LimitadorEnvio? limitador,
  DateTime Function()? relogio,
  WidgetBuilder? construtorJulgando,
  Widget Function(
    BuildContext context,
    ResultadoFeitico resultado,
    VoidCallback onContinuar,
  )?
  construtorResultado,
}) {
  return showModalBottomSheet<ResultadoFeitico>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Papel.paper.withValues(alpha: 0),
    barrierColor: Papel.scrim,
    builder: (sheetContext) {
      return FolhaFeitico(
        feiticoAtual: feiticoAtual,
        totalFeiticos: totalFeiticos,
        sugestoes: sugestoes,
        onLancar: onLancar,
        limitador: limitador,
        relogio: relogio,
        construtorJulgando: construtorJulgando,
        construtorResultado: construtorResultado,
      );
    },
  );
}

/// Folha roxa de entrada, julgamento e exibição do resultado do Feitiço Livre.
class FolhaFeitico extends StatefulWidget {
  /// Cria a folha para o [feiticoAtual] de [totalFeiticos] com [sugestoes] e callback [onLancar].
  const FolhaFeitico({
    super.key,
    required this.feiticoAtual,
    required this.totalFeiticos,
    required this.sugestoes,
    required this.onLancar,
    this.limitador,
    this.relogio,
    this.construtorJulgando,
    this.construtorResultado,
  });

  /// Número ordinal do feitiço neste combate (base 1).
  final int feiticoAtual;

  /// Quantidade máxima de feitiços permitidos neste combate.
  final int totalFeiticos;

  /// Chips de sugestão sorteados para este combate.
  final List<String> sugestoes;

  /// Callback acionado com o texto já higienizado ao tocar **Lançar**.
  final FutureOr<ResultadoFeitico?> Function(String textoHigienizado) onLancar;

  /// Limitador opcional de cadência (cria instância própria se omitido).
  final LimitadorEnvio? limitador;

  /// Fonte de horário opcional para tornar o cooldown determinístico em testes.
  final DateTime Function()? relogio;

  /// Construtor opcional para o estado enquanto a IA julga o feitiço.
  final WidgetBuilder? construtorJulgando;

  /// Construtor opcional para trocar a folha para o resultado após o julgamento.
  final Widget Function(
    BuildContext context,
    ResultadoFeitico resultado,
    VoidCallback onContinuar,
  )?
  construtorResultado;

  @override
  State<FolhaFeitico> createState() => _FolhaFeiticoState();
}

class _FolhaFeiticoState extends State<FolhaFeitico>
    with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  late final LimitadorEnvio _limitador;
  late final AnimationController _popController;
  late final Animation<double> _popEscala;

  Timer? _timerCooldown;
  bool _julgando = false;
  ResultadoFeitico? _resultado;
  bool _animacoesDesabilitadas = false;

  DateTime _agora() => (widget.relogio ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _limitador = widget.limitador ?? LimitadorEnvio();
    _popController = AnimationController(vsync: this, duration: Tempos.pop);
    _popEscala = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _popController, curve: Curves.easeOutBack),
    );
    _agendarFimCooldown(_agora());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animacoesDesabilitadas =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_animacoesDesabilitadas) {
      _popController.value = 1.0;
    } else if (_popController.status == AnimationStatus.dismissed) {
      _popController.forward();
    }
  }

  @override
  void dispose() {
    _timerCooldown?.cancel();
    _popController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _agendarFimCooldown(DateTime agora) {
    _timerCooldown?.cancel();
    final restante = _limitador.tempoRestante(agora);
    if (restante <= Duration.zero) {
      return;
    }
    _timerCooldown = Timer(restante, () {
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _aplicarSugestao(String sugestao) {
    if (_julgando) {
      return;
    }
    _controller.value = TextEditingValue(
      text: sugestao,
      selection: TextSelection.collapsed(offset: sugestao.length),
    );
    setState(() {});
  }

  Future<void> _tentarLancar() async {
    if (_julgando) {
      return;
    }
    final limpo = higienizar(_controller.text);
    final agora = _agora();
    if (limpo == null || !_limitador.tentarEnviar(agora)) {
      return;
    }
    _agendarFimCooldown(agora);
    FocusManager.instance.primaryFocus?.unfocus();

    try {
      final retorno = widget.onLancar(limpo);
      if (retorno is Future<ResultadoFeitico?>) {
        setState(() {
          _julgando = true;
        });
        final resultado = await retorno;
        if (!mounted) {
          return;
        }
        setState(() {
          _julgando = false;
          _resultado = resultado;
        });
        return;
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _julgando = false;
        _resultado = retorno;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _julgando = false;
      });
    }
  }

  void _fecharComResultado() {
    Navigator.of(context).maybePop(_resultado);
  }

  Widget _construirCorpoEntrada() {
    final contagem = contarCaracteresFeitico(_controller.text);
    final podeLancar =
        !_julgando &&
        higienizar(_controller.text) != null &&
        _limitador.podeEnviar(_agora());

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icone(NomeIcone.feitico, tamanho: 22),
            const SizedBox(width: Espaco.s2),
            TextoContornado(
              'Feitiço ${widget.feiticoAtual} de ${widget.totalFeiticos}',
              contorno: Matizes.purple.edge,
              tamanho: 16,
            ),
          ],
        ),
        const SizedBox(height: Espaco.s2),
        TextoContornado(
          'O que você faz?',
          contorno: Matizes.purple.edge,
          tamanho: 22,
          alinhamento: TextAlign.center,
        ),
        const SizedBox(height: Espaco.s3),
        Container(
          decoration: BoxDecoration(
            color: Papel.paper,
            borderRadius: BorderRadius.circular(Raios.md),
            border: Border.all(color: Matizes.purple.edge, width: Contornos.md),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: Espaco.s3,
            vertical: Espaco.s1,
          ),
          child: TextField(
            controller: _controller,
            enabled: !_julgando,
            maxLines: 1,
            maxLength: Regras.limiteTextoFeitico,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _tentarLancar(),
            onChanged: (_) => setState(() {}),
            style: const TextStyle(
              fontFamily: Fontes.texto,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: CoresJogo.tinta,
            ),
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'Escreva seu feitiço…',
              hintStyle: TextStyle(
                fontFamily: Fontes.texto,
                fontSize: 15,
                color: Papel.tinta3,
              ),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: Espaco.s2),
            ),
            buildCounter: (
              _, {
              required currentLength,
              required isFocused,
              required maxLength,
            }) => const SizedBox.shrink(),
          ),
        ),
        const SizedBox(height: Espaco.s2),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextoContornado(
              'Vale qualquer ideia',
              contorno: Matizes.purple.edge,
              tamanho: 13,
            ),
            TextoContornado(
              '$contagem/${Regras.limiteTextoFeitico}',
              contorno: Matizes.purple.edge,
              tamanho: 13,
            ),
          ],
        ),
        if (widget.sugestoes.isNotEmpty) ...[
          const SizedBox(height: Espaco.s3),
          Wrap(
            spacing: Espaco.s2,
            runSpacing: Espaco.s2,
            children: [
              for (final sugestao in widget.sugestoes)
                Chunk(
                  matiz: Matizes.cloud,
                  raio: Raios.sm,
                  lip: Lip.sm,
                  semantica: 'Sugestão: $sugestao',
                  padding: const EdgeInsets.symmetric(
                    horizontal: Espaco.s3,
                    vertical: Espaco.s2,
                  ),
                  onTap: () => _aplicarSugestao(sugestao),
                  child: Text(
                    sugestao,
                    style: const TextStyle(
                      fontFamily: Fontes.texto,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: CoresJogo.tinta,
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: Espaco.s4),
        Chunk(
          matiz: Matizes.purple,
          habilitado: podeLancar,
          semantica: 'Lançar feitiço',
          onTap: _tentarLancar,
          child: TextoContornado(
            'Lançar',
            contorno: podeLancar
                ? Matizes.purple.edge
                : Matizes.desabilitado.edge,
            tamanho: 18,
            alinhamento: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _construirCorpoJulgando() {
    if (widget.construtorJulgando != null) {
      return widget.construtorJulgando!(context);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Espaco.s6),
      child: Center(
        child: TextoContornado(
          'O destino decide…',
          contorno: Matizes.purple.edge,
          tamanho: 18,
          alinhamento: TextAlign.center,
        ),
      ),
    );
  }

  Widget _construirCorpoResultado(ResultadoFeitico resultado) {
    if (widget.construtorResultado != null) {
      return widget.construtorResultado!(
        context,
        resultado,
        _fecharComResultado,
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextoContornado(
          resultado.veredito.interpretacao,
          contorno: Matizes.purple.edge,
          tamanho: 18,
          alinhamento: TextAlign.center,
        ),
        const SizedBox(height: Espaco.s3),
        Chunk(
          matiz: Matizes.purple,
          semantica: 'Continuar',
          onTap: _fecharComResultado,
          child: TextoContornado(
            'Continuar',
            contorno: Matizes.purple.edge,
            tamanho: 18,
            alinhamento: TextAlign.center,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final maxAltura = MediaQuery.sizeOf(context).height * 0.9;

    final Widget conteudo;
    if (_julgando) {
      conteudo = _construirCorpoJulgando();
    } else if (_resultado != null) {
      conteudo = _construirCorpoResultado(_resultado!);
    } else {
      conteudo = _construirCorpoEntrada();
    }

    final folha = ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxAltura),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Matizes.purple.top,
              Matizes.purple.base,
              Matizes.purple.bottom,
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(Raios.xl),
          ),
          border: Border.all(color: Matizes.purple.edge, width: Contornos.md),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              Espaco.s4,
              Espaco.s4,
              Espaco.s4,
              viewInsetsBottom + Espaco.s4,
            ),
            child: conteudo,
          ),
        ),
      ),
    );

    final folhaAnimada = _animacoesDesabilitadas
        ? folha
        : AnimatedBuilder(
            animation: _popEscala,
            builder: (context, child) {
              return Transform.scale(
                scale: _popEscala.value,
                alignment: Alignment.bottomCenter,
                child: child,
              );
            },
            child: folha,
          );

    return PopScope(
      canPop: !_julgando && _resultado == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_julgando && _resultado != null) {
          Navigator.of(context).pop(_resultado);
        }
      },
      child: folhaAnimada,
    );
  }
}
