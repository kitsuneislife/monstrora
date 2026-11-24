import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';

/// Identificadores de ícones permitidos para itens gerados pela camada de IA.
enum IconeItem {
  espada,
  machado,
  cajado,
  adaga,
  armadura,
  escudo,
  capa,
  anel,
  colar,
  amuleto,
  meia,
  chapeu,
}

/// Conteúdo narrativo associado a uma sala específica de um andar.
class ConteudoSala {
  /// Cria o conteúdo de uma sala pelo seu [indice] no andar.
  const ConteudoSala({required this.indice, this.monstro, this.evento});

  /// Reconstrói [ConteudoSala] a partir de JSON.
  factory ConteudoSala.fromJson(Map<String, dynamic> json) {
    return ConteudoSala(
      indice: (json['indice'] as num).toInt(),
      monstro: json['monstro'] == null
          ? null
          : ConteudoMonstro.fromJson(
              Map<String, dynamic>.from(json['monstro'] as Map),
            ),
      evento: json['evento'] == null
          ? null
          : ConteudoEvento.fromJson(
              Map<String, dynamic>.from(json['evento'] as Map),
            ),
    );
  }

  /// Índice da coluna da sala no andar.
  final int indice;

  /// Conteúdo do monstro quando a sala for de combate.
  final ConteudoMonstro? monstro;

  /// Conteúdo do evento quando a sala for de evento.
  final ConteudoEvento? evento;

  /// Converte este conteúdo de sala para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'indice': indice,
    'monstro': monstro?.toJson(),
    'evento': evento?.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConteudoSala &&
          runtimeType == other.runtimeType &&
          indice == other.indice &&
          monstro == other.monstro &&
          evento == other.evento;

  @override
  int get hashCode => Object.hash(indice, monstro, evento);
}

/// Conjunto de conteúdos gerados para as salas de combate e evento de um andar.
class Andar {
  /// Cria um andar com a lista de conteúdos de [salas].
  const Andar({required this.salas});

  /// Reconstrói [Andar] a partir de JSON.
  factory Andar.fromJson(Map<String, dynamic> json) {
    return Andar(
      salas: List<ConteudoSala>.unmodifiable(
        (json['salas'] as List<dynamic>).map(
          (e) => ConteudoSala.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      ),
    );
  }

  /// Conteúdos das salas que possuem monstro ou evento neste andar.
  final List<ConteudoSala> salas;

  /// Retorna o conteúdo da sala no [indice] informado, ou `null` se não houver.
  ConteudoSala? salaNoIndice(int indice) {
    for (final sala in salas) {
      if (sala.indice == indice) {
        return sala;
      }
    }
    return null;
  }

  /// Converte este andar para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'salas': [for (final sala in salas) sala.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Andar &&
          runtimeType == other.runtimeType &&
          _listasIguais(salas, other.salas);

  @override
  int get hashCode => Object.hashAll(salas);
}

/// Contexto enviado para gerar monstros e eventos de um andar.
class ContextoAndar {
  /// Cria o contexto de geração para o [andar] com [tema] e [tiposDasSalas].
  const ContextoAndar({
    required this.andar,
    required this.tema,
    this.monstrosUsados = const [],
    required this.tiposDasSalas,
  });

  /// Número do andar a gerar (1 a 7).
  final int andar;

  /// Tema narrativo da partida.
  final String tema;

  /// Nomes de monstros já encontrados na partida para evitar repetições.
  final List<String> monstrosUsados;

  /// Mapa de índice de coluna para o [TipoSala] correspondente no andar.
  final Map<int, TipoSala> tiposDasSalas;
}

/// Contexto enviado para julgar um feitiço livre conjurado pelo jogador.
class ContextoFeitico {
  /// Cria o contexto de julgamento para o feitiço descrito em [texto].
  const ContextoFeitico({
    required this.texto,
    required this.monstro,
    required this.pvHeroi,
    required this.pvMonstro,
    required this.andar,
    this.elementoAtivo = Elemento.nenhum,
  });

  /// Texto do feitiço já higienizado pela camada de regras.
  final String texto;

  /// Monstro enfrentado no combate atual.
  final ConteudoMonstro monstro;

  /// Pontos de vida atuais do herói.
  final int pvHeroi;

  /// Pontos de vida atuais do monstro.
  final int pvMonstro;

  /// Número do andar atual da partida.
  final int andar;

  /// Elemento da criatura ativa do jogador, usado no juiz local.
  final Elemento elementoAtivo;
}

/// Resumo da trajetória do jogador usado para personalizar o chefe final.
class ResumoPartida {
  /// Cria um resumo com [itens], [feiticosMarcantes], [monstrosDerrotados] e [tema].
  const ResumoPartida({
    this.itens = const [],
    this.feiticosMarcantes = const [],
    this.monstrosDerrotados = const [],
    this.tema = 'Masmorra Viva',
  });

  /// Nomes dos itens marcantes obtidos na partida.
  final List<String> itens;

  /// Feitiços livres mais memoráveis conjurados pelo jogador.
  final List<String> feiticosMarcantes;

  /// Nomes dos monstros derrotados ao longo da descida.
  final List<String> monstrosDerrotados;

  /// Tema narrativo da partida.
  final String tema;
}

/// Contrato único para obtenção de conteúdo narrativo (remoto, local ou falso).
abstract class FonteConteudo {
  /// Gera monstros e eventos para as salas descritas em [contexto].
  Future<Andar> gerarAndar(ContextoAndar contexto);

  /// Interpreta e julga qualitativamente o feitiço descrito em [contexto].
  Future<Veredito> julgarFeitico(ContextoFeitico contexto);

  /// Cria nome, descrição, efeito especial (quando aplicável) e ícone para [item].
  Future<NomeItem> batizarItem(
    ItemSorteado item, {
    String tema = 'Masmorra Viva',
  });

  /// Gera o chefe final e suas falas de fase com base no [resumo] da partida.
  Future<ConteudoChefe> gerarChefe(ResumoPartida resumo);
}

bool _listasIguais<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
