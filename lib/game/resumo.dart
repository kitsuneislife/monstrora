import 'dart:math';

import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/modelos/partida.dart';
import 'package:masmorra_viva/game/taverna.dart' as taverna;

/// Registro imutável de um feitiço lançado durante a partida com sua criatividade.
class FeiticoRegistrado {
  /// Cria um registro de feitiço com [texto] higienizado e nota [criatividade].
  const FeiticoRegistrado({required this.texto, required this.criatividade});

  /// Reconstrói [FeiticoRegistrado] a partir de JSON.
  factory FeiticoRegistrado.fromJson(Map<String, dynamic> json) {
    return FeiticoRegistrado(
      texto: json['texto'] as String,
      criatividade: (json['criatividade'] as num).toInt(),
    );
  }

  /// Texto do feitiço escrito pelo jogador.
  final String texto;

  /// Nota de criatividade de 1 a 5 atribuída pelo julgamento.
  final int criatividade;

  /// Converte este registro para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'texto': texto,
    'criatividade': criatividade,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FeiticoRegistrado &&
          runtimeType == other.runtimeType &&
          texto == other.texto &&
          criatividade == other.criatividade;

  @override
  int get hashCode => Object.hash(texto, criatividade);
}

/// Seleciona o feitiço de maior criatividade; empates escolhem o mais recente.
FeiticoRegistrado? selecionarMelhorFeitico(List<FeiticoRegistrado> feiticos) {
  FeiticoRegistrado? melhor;
  for (final feitico in feiticos) {
    if (feitico.texto.trim().isEmpty) {
      continue;
    }
    if (melhor == null || feitico.criatividade >= melhor.criatividade) {
      melhor = feitico;
    }
  }
  return melhor;
}

/// Resumo consolidado exibido na tela de fim e convertido para o recorde da meta.
class ResumoFim {
  /// Cria um resumo de encerramento da partida.
  const ResumoFim({
    required this.vitoria,
    required this.andarAlcancado,
    required this.monstrosDerrotados,
    required this.ouroGanho,
    this.melhorFeitico,
    required this.novoRecorde,
    required this.novoRecordeAndar,
    required this.novoRecordeFeitico,
    required this.maiorAndarRecorde,
  });

  /// Verdadeiro quando o jogador derrotou o chefe no andar 8.
  final bool vitoria;

  /// Maior andar alcançado na partida encerrada.
  final int andarAlcancado;

  /// Quantidade de monstros (incluindo o chefe, se vencido) derrotados na descida.
  final int monstrosDerrotados;

  /// Total de ouro ganho durante a descida.
  final int ouroGanho;

  /// Feitiço de maior criatividade na partida, se algum foi lançado.
  final FeiticoRegistrado? melhorFeitico;

  /// Verdadeiro quando a partida superou o recorde de andar ou de feitiço.
  final bool novoRecorde;

  /// Verdadeiro quando [andarAlcancado] superou o recorde anterior de andar.
  final bool novoRecordeAndar;

  /// Verdadeiro quando [melhorFeitico] superou o recorde anterior em estrelas.
  final bool novoRecordeFeitico;

  /// Maior andar já alcançado após considerar esta partida.
  final int maiorAndarRecorde;

  /// Título principal exibido no topo da tela de fim.
  String get titulo =>
      vitoria ? 'Você venceu a Masmorra' : 'Você caiu no andar $andarAlcancado';

  /// Converte este resumo para o modelo de atualização de recorde em `taverna.dart`.
  taverna.ResumoFim paraMeta() {
    return taverna.ResumoFim(
      andarAlcancado: andarAlcancado,
      vitoria: vitoria,
      melhorFeiticoNome: melhorFeitico?.texto,
      melhorFeiticoEstrelas: melhorFeitico?.criatividade ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResumoFim &&
          runtimeType == other.runtimeType &&
          vitoria == other.vitoria &&
          andarAlcancado == other.andarAlcancado &&
          monstrosDerrotados == other.monstrosDerrotados &&
          ouroGanho == other.ouroGanho &&
          melhorFeitico == other.melhorFeitico &&
          novoRecorde == other.novoRecorde &&
          novoRecordeAndar == other.novoRecordeAndar &&
          novoRecordeFeitico == other.novoRecordeFeitico &&
          maiorAndarRecorde == other.maiorAndarRecorde;

  @override
  int get hashCode => Object.hash(
    vitoria,
    andarAlcancado,
    monstrosDerrotados,
    ouroGanho,
    melhorFeitico,
    novoRecorde,
    novoRecordeAndar,
    novoRecordeFeitico,
    maiorAndarRecorde,
  );
}

/// Monta o [ResumoFim] de [partida] comparando com [metaAnterior].
ResumoFim montarResumoFim({
  required Partida partida,
  required bool vitoria,
  required Meta metaAnterior,
  List<FeiticoRegistrado> feiticos = const [],
  int? andarFallback,
}) {
  final andarAlcancado = partida.salaAtualAndar ?? andarFallback ?? 0;
  final melhorFeitico = selecionarMelhorFeitico(feiticos);
  final novoRecordeAndar = andarAlcancado > metaAnterior.recorde.maiorAndar;
  final novoRecordeFeitico =
      melhorFeitico != null &&
      melhorFeitico.criatividade > metaAnterior.recorde.melhorFeiticoEstrelas;
  final maiorAndarRecorde = max(
    metaAnterior.recorde.maiorAndar,
    andarAlcancado,
  );

  return ResumoFim(
    vitoria: vitoria,
    andarAlcancado: andarAlcancado,
    monstrosDerrotados: partida.monstrosDerrotados.length,
    ouroGanho: partida.ouroGanho,
    melhorFeitico: melhorFeitico,
    novoRecorde: novoRecordeAndar || novoRecordeFeitico,
    novoRecordeAndar: novoRecordeAndar,
    novoRecordeFeitico: novoRecordeFeitico,
    maiorAndarRecorde: maiorAndarRecorde,
  );
}
