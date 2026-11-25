import 'dart:math';

import 'package:masmorra_viva/game/colecao.dart';
import 'package:masmorra_viva/game/iniciais.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/criatura.dart';
import 'package:masmorra_viva/game/modelos/heroi.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/regras.dart';

export 'package:masmorra_viva/game/modelos/meta.dart'
    show Melhoria, RamoMelhoria;

/// Metadados e custos das melhorias permanentes da Taverna.
extension MelhoriaInfo on Melhoria {
  /// Nome de exibição da melhoria na Taverna.
  String get nome => switch (this) {
    Melhoria.coracaoDePedra => 'Coração de Pedra',
    Melhoria.bracoForte => 'Braço Forte',
    Melhoria.peleGrossa => 'Pele Grossa',
    Melhoria.segundaFaisca => 'Segunda Faísca',
    Melhoria.mochilaVelha => 'Mochila Velha',
    Melhoria.bolsaDeIscas => 'Bolsa de Iscas',
    Melhoria.brasaAcolhedora => 'Brasa Acolhedora',
    Melhoria.instintoSelvagem => 'Instinto Selvagem',
    Melhoria.lacoFirme => 'Laço Firme',
  };

  /// Descrição resumida do bônus concedido por nível.
  String get descricao => switch (this) {
    Melhoria.coracaoDePedra =>
      '+${Regras.bonusPvCoracaoDePedra} de vida máxima por nível',
    Melhoria.bracoForte => '+${Regras.bonusAtqBracoForte} de ataque por nível',
    Melhoria.peleGrossa => '+${Regras.bonusDefPeleGrossa} de defesa por nível',
    Melhoria.segundaFaisca =>
      '+${Regras.bonusFeiticoSegundaFaisca} Feitiço Livre por combate',
    Melhoria.mochilaVelha =>
      '+${Regras.bonusPocaoMochilaVelha} poção no início da partida',
    Melhoria.bolsaDeIscas =>
      '+${Regras.bonusIscaBolsaDeIscas} isca inicial por nível',
    Melhoria.brasaAcolhedora =>
      'Fogueiras curam +${(Regras.bonusCuraBrasaAcolhedora * 100).round()}% da vida por nível',
    Melhoria.instintoSelvagem =>
      'O golpe forte recarrega ${Regras.bonusRecargaInstintoSelvagem} turno mais rápido',
    Melhoria.lacoFirme =>
      '+${(Regras.bonusDomarLacoFirme * 100).round()}% de chance de domar por nível',
  };

  /// Lista de custos em ouro para cada nível da melhoria.
  List<int> get custos => switch (this) {
    Melhoria.coracaoDePedra => Regras.custosCoracaoDePedra,
    Melhoria.bracoForte => Regras.custosBracoForte,
    Melhoria.peleGrossa => Regras.custosPeleGrossa,
    Melhoria.segundaFaisca => Regras.custosSegundaFaisca,
    Melhoria.mochilaVelha => Regras.custosMochilaVelha,
    Melhoria.bolsaDeIscas => Regras.custosBolsaDeIscas,
    Melhoria.brasaAcolhedora => Regras.custosBrasaAcolhedora,
    Melhoria.instintoSelvagem => Regras.custosInstintoSelvagem,
    Melhoria.lacoFirme => Regras.custosLacoFirme,
  };

  /// Nível máximo que pode ser comprado para esta melhoria.
  int get nivelMaximo => custos.length;

  /// Ramo da árvore ao qual esta melhoria pertence.
  RamoMelhoria get ramo => switch (this) {
    Melhoria.coracaoDePedra ||
    Melhoria.peleGrossa ||
    Melhoria.brasaAcolhedora => RamoMelhoria.vigor,
    Melhoria.bracoForte ||
    Melhoria.segundaFaisca ||
    Melhoria.instintoSelvagem => RamoMelhoria.garra,
    Melhoria.bolsaDeIscas ||
    Melhoria.mochilaVelha ||
    Melhoria.lacoFirme => RamoMelhoria.domador,
  };

  /// Patamar da melhoria no ramo (`1` ou `2`).
  int get tier => switch (this) {
    Melhoria.brasaAcolhedora ||
    Melhoria.instintoSelvagem ||
    Melhoria.lacoFirme => 2,
    _ => 1,
  };

  /// Resumo curto do efeito total concedido em [nivel] para chips da UI.
  String resumoEfeito(int nivel) {
    if (nivel <= 0) return '—';
    return switch (this) {
      Melhoria.coracaoDePedra => '+${nivel * Regras.bonusPvCoracaoDePedra} PV',
      Melhoria.bracoForte => '+${nivel * Regras.bonusAtqBracoForte} ATQ',
      Melhoria.peleGrossa => '+${nivel * Regras.bonusDefPeleGrossa} DEF',
      Melhoria.segundaFaisca => () {
        final total = nivel * Regras.bonusFeiticoSegundaFaisca;
        return '+$total ${total == 1 ? 'feitiço' : 'feitiços'}';
      }(),
      Melhoria.mochilaVelha => () {
        final total = nivel * Regras.bonusPocaoMochilaVelha;
        return '+$total ${total == 1 ? 'poção' : 'poções'}';
      }(),
      Melhoria.bolsaDeIscas => () {
        final total = nivel * Regras.bonusIscaBolsaDeIscas;
        return '+$total ${total == 1 ? 'isca' : 'iscas'}';
      }(),
      Melhoria.brasaAcolhedora =>
        '+${(nivel * Regras.bonusCuraBrasaAcolhedora * 100).round()}% cura',
      Melhoria.instintoSelvagem =>
        '-${nivel * Regras.bonusRecargaInstintoSelvagem} recarga',
      Melhoria.lacoFirme =>
        '+${(nivel * Regras.bonusDomarLacoFirme * 100).round()}% domar',
    };
  }
}

/// Metadados e composição dos ramos da árvore de melhorias da Taverna.
extension RamoInfo on RamoMelhoria {
  /// Nome de exibição do ramo na Taverna.
  String get nome => switch (this) {
    RamoMelhoria.vigor => 'Vigor',
    RamoMelhoria.garra => 'Garra',
    RamoMelhoria.domador => 'Domador',
  };

  /// Lema curto que resume o foco do ramo.
  String get lema => switch (this) {
    RamoMelhoria.vigor => 'Aguentar mais um andar',
    RamoMelhoria.garra => 'Bater forte e sem trégua',
    RamoMelhoria.domador => 'Domar e preparar a equipe',
  };

  /// Melhorias do ramo com tier 1 na ordem padrão e tier 2 por último.
  List<Melhoria> get melhorias => switch (this) {
    RamoMelhoria.vigor => const [
      Melhoria.coracaoDePedra,
      Melhoria.peleGrossa,
      Melhoria.brasaAcolhedora,
    ],
    RamoMelhoria.garra => const [
      Melhoria.bracoForte,
      Melhoria.segundaFaisca,
      Melhoria.instintoSelvagem,
    ],
    RamoMelhoria.domador => const [
      Melhoria.bolsaDeIscas,
      Melhoria.mochilaVelha,
      Melhoria.lacoFirme,
    ],
  };
}

/// Soma dos níveis comprados nas melhorias de tier 1 de [ramo].
int investidoNoRamo(Meta meta, RamoMelhoria ramo) {
  var total = 0;
  for (final melhoria in ramo.melhorias) {
    if (melhoria.tier == 1) {
      total += meta.nivelDe(melhoria);
    }
  }
  return total;
}

/// Verdadeiro se [melhoria] já está liberada para compra em [meta].
bool desbloqueada(Meta meta, Melhoria melhoria) {
  if (melhoria.tier == 1) return true;
  return investidoNoRamo(meta, melhoria.ramo) >= Regras.investimentoTier2;
}

/// Quantos níveis de tier 1 ainda faltam para desbloquear [melhoria].
int faltaParaDesbloquear(Meta meta, Melhoria melhoria) {
  if (desbloqueada(meta, melhoria)) return 0;
  return Regras.investimentoTier2 - investidoNoRamo(meta, melhoria.ramo);
}

/// Resumo dos resultados de uma partida encerrada para registro na meta.
class ResumoFim {
  /// Cria um resumo imutável de encerramento de partida.
  const ResumoFim({
    required this.andarAlcancado,
    required this.vitoria,
    this.melhorFeiticoNome,
    this.melhorFeiticoEstrelas = 0,
  });

  /// Maior andar alcançado durante a partida.
  final int andarAlcancado;

  /// Indica se o jogador derrotou o chefe final.
  final bool vitoria;

  /// Texto/nome do feitiço com maior nota de criatividade na partida.
  final String? melhorFeiticoNome;

  /// Quantidade de estrelas recebida pelo melhor feitiço da partida.
  final int melhorFeiticoEstrelas;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResumoFim &&
          runtimeType == other.runtimeType &&
          andarAlcancado == other.andarAlcancado &&
          vitoria == other.vitoria &&
          melhorFeiticoNome == other.melhorFeiticoNome &&
          melhorFeiticoEstrelas == other.melhorFeiticoEstrelas;

  @override
  int get hashCode => Object.hash(
    andarAlcancado,
    vitoria,
    melhorFeiticoNome,
    melhorFeiticoEstrelas,
  );
}

/// Retorna o custo em ouro do próximo nível de [melhoria], ou `null` no máximo.
int? custoProximo(Meta meta, Melhoria melhoria) {
  final nivelAtual = meta.nivelDe(melhoria);
  if (nivelAtual >= melhoria.nivelMaximo) {
    return null;
  }
  return melhoria.custos[max(0, nivelAtual)];
}

/// Retorna quanto ouro falta para comprar o próximo nível de [melhoria].
///
/// Devolve `0` se a melhoria já estiver no nível máximo ou puder ser comprada.
int faltam(Meta meta, Melhoria melhoria) {
  final custo = custoProximo(meta, melhoria);
  if (custo == null || meta.ouro >= custo) {
    return 0;
  }
  return custo - meta.ouro;
}

/// Compra o próximo nível de [melhoria] descontando o ouro de [meta].
///
/// Lança [StateError] se a melhoria estiver bloqueada, já estiver no nível
/// máximo ou se o ouro disponível for insuficiente.
Meta comprar(Meta meta, Melhoria melhoria) {
  if (!desbloqueada(meta, melhoria)) {
    throw StateError(
      'Melhoria ${melhoria.nome} bloqueada: faltam '
      '${faltaParaDesbloquear(meta, melhoria)} níveis em ${melhoria.ramo.nome}.',
    );
  }
  final custo = custoProximo(meta, melhoria);
  if (custo == null) {
    throw StateError('Melhoria ${melhoria.nome} já está no nível máximo.');
  }
  if (meta.ouro < custo) {
    throw StateError(
      'Ouro insuficiente para ${melhoria.nome}: '
      'custo $custo, disponível ${meta.ouro}.',
    );
  }
  final nivelAtual = max(0, meta.nivelDe(melhoria));
  final novosNiveis = Map<Melhoria, int>.from(meta.niveisMelhorias);
  novosNiveis[melhoria] = nivelAtual + 1;
  return meta.copyWith(
    ouro: meta.ouro - custo,
    niveisMelhorias: Map<Melhoria, int>.unmodifiable(novosNiveis),
  );
}

/// Constrói o [Heroi] (domador) inicial aplicando as melhorias de [meta] e a criatura [inicial].
Heroi heroiInicial(Meta meta, {Elemento inicial = Elemento.fogo}) {
  final bonusPv =
      meta.nivelDe(Melhoria.coracaoDePedra) * Regras.bonusPvCoracaoDePedra;
  final bonusAtq =
      meta.nivelDe(Melhoria.bracoForte) * Regras.bonusAtqBracoForte;
  final bonusDef =
      meta.nivelDe(Melhoria.peleGrossa) * Regras.bonusDefPeleGrossa;
  final bonusCuraFogueira =
      meta.nivelDe(Melhoria.brasaAcolhedora) * Regras.bonusCuraBrasaAcolhedora;
  final reducaoRecarga =
      meta.nivelDe(Melhoria.instintoSelvagem) *
      Regras.bonusRecargaInstintoSelvagem;
  final bonusDomar =
      meta.nivelDe(Melhoria.lacoFirme) * Regras.bonusDomarLacoFirme;
  final pocoes =
      Regras.pocoesIniciais +
      meta.nivelDe(Melhoria.mochilaVelha) * Regras.bonusPocaoMochilaVelha;
  final iscas =
      Regras.iscasIniciais +
      meta.nivelDe(Melhoria.bolsaDeIscas) * Regras.bonusIscaBolsaDeIscas +
      bonusIscaColecao(meta);
  final criatura = Criatura.inicial(inicialDe(inicial), bonusPv: bonusPv);
  return Heroi(
    equipe: List<Criatura>.unmodifiable([criatura]),
    iscas: iscas,
    bonusPv: bonusPv,
    bonusAtq: bonusAtq,
    bonusDef: bonusDef,
    bonusCuraFogueira: bonusCuraFogueira,
    reducaoRecarga: reducaoRecarga,
    bonusDomar: bonusDomar,
    pocoes: pocoes,
  );
}

/// Retorna o total de Feitiços Livres disponíveis por combate segundo [meta].
int feiticosPorCombate(Meta meta) {
  return Regras.feiticosBase +
      meta.nivelDe(Melhoria.segundaFaisca) * Regras.bonusFeiticoSegundaFaisca;
}

/// Soma [quantidade] positiva ao ouro persistente de [meta].
Meta registrarOuro(Meta meta, int quantidade) {
  if (quantidade <= 0) {
    return meta;
  }
  return meta.copyWith(ouro: meta.ouro + quantidade);
}

String _chaveNomeCodex(String nome) => nome.trim().toLowerCase();

/// Registra [item] no Codex de [meta] se for lendário e ainda não catalogado.
Meta registrarLendario(Meta meta, Item item, {String dataIso = ''}) {
  if (item.raridade != Raridade.lendario) {
    return meta;
  }
  final chaveNome = _chaveNomeCodex(item.nome);
  if (meta.codex.any((entrada) => _chaveNomeCodex(entrada.nome) == chaveNome)) {
    return meta;
  }
  return meta.copyWith(
    codex: List<EntradaCodex>.unmodifiable([
      ...meta.codex,
      EntradaCodex(
        id: item.id,
        nome: item.nome,
        descricao: item.descricao,
        efeito: item.efeitoEspecial,
        icone: item.icone,
        dataIso: dataIso,
      ),
    ]),
  );
}

/// Atualiza estatísticas e recordes de [meta] com o [resumo] da partida.
Meta registrarFim(Meta meta, ResumoFim resumo) {
  final atual = meta.recorde;
  final nomeFeitico = resumo.melhorFeiticoNome;
  final superouFeitico =
      nomeFeitico != null &&
      nomeFeitico.isNotEmpty &&
      resumo.melhorFeiticoEstrelas > atual.melhorFeiticoEstrelas;

  final novoRecorde = RecordeMeta(
    maiorAndar: max(atual.maiorAndar, resumo.andarAlcancado),
    partidasJogadas: atual.partidasJogadas + 1,
    vitorias: atual.vitorias + (resumo.vitoria ? 1 : 0),
    melhorFeiticoNome: superouFeitico ? nomeFeitico : atual.melhorFeiticoNome,
    melhorFeiticoEstrelas: superouFeitico
        ? resumo.melhorFeiticoEstrelas
        : atual.melhorFeiticoEstrelas,
  );
  return meta.copyWith(recorde: novoRecorde);
}
