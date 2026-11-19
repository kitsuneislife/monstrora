import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/taverna.dart' as taverna;

/// Controla a meta-progressão em memória (ouro, melhorias da Taverna, Codex e recordes).
class MetaController extends Notifier<Meta> {
  @override
  Meta build() => const Meta.inicial();

  /// Compra o próximo nível de [melhoria] delegando a validação para `taverna.dart`.
  void comprarMelhoria(Melhoria melhoria) {
    state = taverna.comprar(state, melhoria);
  }

  /// Soma [quantidade] de ouro diretamente à meta (D-14).
  void adicionarOuro(int quantidade) {
    state = taverna.registrarOuro(state, quantidade);
  }

  /// Cataloga [item] no Codex caso seja lendário e ainda não registrado.
  void registrarItemLendario(Item item, {String dataIso = ''}) {
    state = taverna.registrarLendario(state, item, dataIso: dataIso);
  }

  /// Atualiza recordes e estatísticas acumuladas ao encerrar uma partida.
  void registrarFimPartida(taverna.ResumoFim resumo) {
    state = taverna.registrarFim(state, resumo);
  }

  /// Substitui o estado completo da meta (usado ao carregar save ou em testes).
  void definirMeta(Meta novaMeta) {
    state = novaMeta;
  }
}

/// Provider global de meta-progressão entre partidas.
final metaProvider = NotifierProvider<MetaController, Meta>(MetaController.new);
