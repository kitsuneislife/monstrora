// ignore: depend_on_referenced_packages
import 'package:characters/characters.dart';
import 'package:masmorra_viva/game/regras.dart';

final RegExp _regexQuebrasETabs = RegExp(r'[\r\n\t]');
final RegExp _regexTagsEControle = RegExp(r'[<>]|[\x00-\x1F\x7F\u0080-\u009F]');
final RegExp _regexEspacosConsecutivos = RegExp(r'\s+');

/// Higieniza o texto livre digitado pelo jogador antes do envio ao juiz.
///
/// Substitui quebras de linha e tabs por espaço, remove `<`, `>` e caracteres de
/// controle, colapsa espaços consecutivos, aplica `trim()` e limita a
/// [Regras.limiteTextoFeitico] grafemas usando `characters`. Devolve `null`
/// quando o resultado fica vazio.
String? higienizar(String bruto) {
  final semQuebras = bruto.replaceAll(_regexQuebrasETabs, ' ');
  final semControle = semQuebras.replaceAll(_regexTagsEControle, '');
  final limpo = semControle.replaceAll(_regexEspacosConsecutivos, ' ').trim();
  if (limpo.isEmpty) {
    return null;
  }
  final cortado = limpo.characters
      .take(Regras.limiteTextoFeitico)
      .toString()
      .trimRight();
  return cortado.isEmpty ? null : cortado;
}

/// Conta os caracteres visuais (grafemas) de [texto] para o contador da UI.
int contarCaracteresFeitico(String texto) => texto.characters.length;

/// Controla a cadência mínima entre envios consecutivos de feitiço livre.
class LimitadorEnvio {
  /// Cria um limitador com intervalo mínimo configurável (padrão: 2 s).
  LimitadorEnvio({this.intervalo = Regras.intervaloFeitico});

  /// Intervalo mínimo exigido entre dois envios válidos.
  final Duration intervalo;

  DateTime? _ultimoEnvio;

  /// Consulta pura (sem efeito colateral) se já é permitido enviar em [agora].
  bool podeEnviar(DateTime agora) {
    final ultimo = _ultimoEnvio;
    if (ultimo == null) {
      return true;
    }
    return agora.difference(ultimo) >= intervalo;
  }

  /// Registra o instante [agora] como último envio realizado.
  void registrarEnvio(DateTime agora) {
    _ultimoEnvio = agora;
  }

  /// Tenta iniciar um envio em [agora]; registra e retorna `true` se liberado.
  bool tentarEnviar(DateTime agora) {
    if (!podeEnviar(agora)) {
      return false;
    }
    registrarEnvio(agora);
    return true;
  }

  /// Retorna quanto tempo falta até o próximo envio permitido em [agora].
  Duration tempoRestante(DateTime agora) {
    final ultimo = _ultimoEnvio;
    if (ultimo == null) {
      return Duration.zero;
    }
    final decorrido = agora.difference(ultimo);
    if (decorrido.isNegative) {
      return intervalo;
    }
    if (decorrido >= intervalo) {
      return Duration.zero;
    }
    return intervalo - decorrido;
  }

  /// Limpa o histórico de envios (usado ao reiniciar ou em testes).
  void reiniciar() {
    _ultimoEnvio = null;
  }
}
