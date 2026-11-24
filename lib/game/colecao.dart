import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/regras.dart';

/// Marco de coleção alcançado ao atingir [domadas] espécies domadas.
class MarcoColecao {
  /// Cria um marco com a quantidade de [domadas] e a recompensa em [ouro].
  const MarcoColecao({required this.domadas, required this.ouro});

  /// Quantidade de espécies domadas exigida para o marco.
  final int domadas;

  /// Ouro concedido ao atingir este marco pela primeira vez.
  final int ouro;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MarcoColecao &&
          runtimeType == other.runtimeType &&
          domadas == other.domadas &&
          ouro == other.ouro;

  @override
  int get hashCode => Object.hash(domadas, ouro);
}

/// Devolve os marcos recém-alcançados ao passar de [domadasAntes] para [domadasDepois].
List<MarcoColecao> marcosAlcancados(int domadasAntes, int domadasDepois) {
  if (domadasDepois <= domadasAntes) {
    return const [];
  }
  final alcancados = <MarcoColecao>[];
  for (var i = 0; i < Regras.marcosColecao.length; i++) {
    final alvo = Regras.marcosColecao[i];
    if (domadasAntes < alvo && domadasDepois >= alvo) {
      alcancados.add(
        MarcoColecao(domadas: alvo, ouro: Regras.ouroMarcoColecao[i]),
      );
    }
  }
  return List<MarcoColecao>.unmodifiable(alcancados);
}

/// Devolve o próximo marco após [domadas], ou `null` quando todos foram atingidos.
MarcoColecao? proximoMarco(int domadas) {
  for (var i = 0; i < Regras.marcosColecao.length; i++) {
    final alvo = Regras.marcosColecao[i];
    if (domadas < alvo) {
      return MarcoColecao(domadas: alvo, ouro: Regras.ouroMarcoColecao[i]);
    }
  }
  return null;
}

/// Bônus de iscas iniciais concedido pela coleção de criaturas em [meta].
int bonusIscaColecao(Meta meta) =>
    meta.especiesDomadas.length >= Regras.metaIscaMarcoColecao
    ? Regras.bonusIscaMarcoColecao
    : 0;
