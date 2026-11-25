import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/dados/save.dart';
import 'package:masmorra_viva/game/colecao.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/taverna.dart' as taverna;

/// Controla a meta-progressão em memória e persiste alterações via [Save].
class MetaController extends Notifier<Meta> {
  bool _avisoPrimeiraMorteExibido = false;

  @override
  Meta build() {
    final inicial = ref.read(metaInicialProvider);
    if (inicial != null) {
      return inicial;
    }
    return ref.read(saveProvider)?.carregarMeta() ?? const Meta.inicial();
  }

  /// Verdadeiro na primeira volta à Taverna após ao menos uma derrota.
  bool get deveAvisarOuroMantido =>
      !_avisoPrimeiraMorteExibido &&
      (state.recorde.partidasJogadas - state.recorde.vitorias) >= 1;

  /// Marca o aviso de ouro mantido após a primeira morte como já exibido.
  void marcarAvisoOuroMantidoExibido() {
    _avisoPrimeiraMorteExibido = true;
  }

  /// Compra o próximo nível de [melhoria] delegando a validação para `taverna.dart`.
  void comprarMelhoria(Melhoria melhoria) {
    state = taverna.comprar(state, melhoria);
    _persistir(state);
  }

  /// Soma [quantidade] de ouro diretamente à meta (D-14).
  void adicionarOuro(int quantidade) {
    state = taverna.registrarOuro(state, quantidade);
    _persistir(state);
  }

  /// Cataloga [item] no Codex caso seja lendário e ainda não registrado.
  void registrarItemLendario(Item item, {String dataIso = ''}) {
    state = taverna.registrarLendario(state, item, dataIso: dataIso);
    _persistir(state);
  }

  /// Atualiza recordes e estatísticas acumuladas ao encerrar uma partida.
  void registrarFimPartida(taverna.ResumoFim resumo) {
    state = taverna.registrarFim(state, resumo);
    _persistir(state);
  }

  /// Registra [especie] como vista no Bestiário.
  List<MarcoColecao> registrarVista(String especie) {
    if (especie.isEmpty || state.especiesVistas.contains(especie)) {
      return const [];
    }
    state = state.copyWith(
      especiesVistas: Set<String>.unmodifiable({
        ...state.especiesVistas,
        especie,
      }),
    );
    _persistir(state);
    return const [];
  }

  /// Registra [especie] como domada (e vista) e credita o ouro de novos marcos.
  List<MarcoColecao> registrarDomada(String especie) {
    if (especie.isEmpty) {
      return const [];
    }
    final jaVista = state.especiesVistas.contains(especie);
    final jaDomada = state.especiesDomadas.contains(especie);
    if (jaVista && jaDomada) {
      return const [];
    }
    final domadasAntes = state.especiesDomadas.length;
    final novasDomadas = jaDomada
        ? state.especiesDomadas
        : Set<String>.unmodifiable({...state.especiesDomadas, especie});
    final marcos = marcosAlcancados(domadasAntes, novasDomadas.length);
    var ouroBonus = 0;
    for (final marco in marcos) {
      ouroBonus += marco.ouro;
    }
    state = state.copyWith(
      ouro: state.ouro + ouroBonus,
      especiesVistas: jaVista
          ? state.especiesVistas
          : Set<String>.unmodifiable({...state.especiesVistas, especie}),
      especiesDomadas: novasDomadas,
    );
    _persistir(state);
    return marcos;
  }

  /// Substitui o estado completo da meta (usado ao carregar save ou em testes).
  void definirMeta(Meta novaMeta) {
    state = novaMeta;
    _persistir(state);
  }

  void _persistir(Meta meta) {
    final save = ref.read(saveProvider);
    if (save != null) {
      unawaited(save.salvarMeta(meta));
    }
  }
}

/// Provider global de meta-progressão entre partidas.
final metaProvider = NotifierProvider<MetaController, Meta>(MetaController.new);
