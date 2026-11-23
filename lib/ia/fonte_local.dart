import 'dart:convert';

import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/game/rng.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';
import 'package:masmorra_viva/ia/validador.dart';

const ConteudoMonstro _monstroPadrao = ConteudoMonstro(
  nome: 'Goblin Errante',
  descricao: 'Uma criatura comum que patrulha corredores esquecidos.',
  personalidade: 'desconfiado e apressado',
  aparencia: AparenciaMonstro(
    corpo: CorpoMonstro.a,
    cor: CorMonstro.verde,
    olhos: OlhosMonstro.angryBlue,
    boca: BocaMonstro.a,
    bracos: BracosMonstro.a,
    pernas: PernasMonstro.a,
  ),
  elemento: Elemento.nenhum,
  fraqueza: Elemento.fogo,
  falaEntrada: 'Quem ousa pisar no meu corredor?',
  falaDerrota: 'Voltarei depois do expediente...',
);

const ConteudoEvento _eventoPadrao = ConteudoEvento(
  titulo: 'Altar Silencioso',
  texto: 'Uma pequena fonte de pedra brilha suavemente no centro da sala.',
  opcoes: [
    OpcaoEvento(
      rotulo: 'Observar com calma',
      resultado: 'Você analisa a sala por um instante e segue em frente.',
      efeito: EfeitoEvento.nada,
      intensidade: Intensidade.leve,
    ),
    OpcaoEvento(
      rotulo: 'Vasculhar o canto',
      resultado:
          'Entre pedras soltas, você encontra algumas moedas esquecidas.',
      efeito: EfeitoEvento.ganhaOuro,
      intensidade: Intensidade.leve,
    ),
    OpcaoEvento(
      rotulo: 'Beber da fonte',
      resultado: 'A água fresca renova parte do seu fôlego.',
      efeito: EfeitoEvento.cura,
      intensidade: Intensidade.leve,
    ),
  ],
);

const Map<Slot, NomeItem> _itensPadraoPorSlot = {
  Slot.arma: NomeItem(
    nome: 'Espada de Reserva',
    descricao: 'Uma lâmina simples, mas sempre confiável na escuridão.',
    icone: 'espada',
  ),
  Slot.armadura: NomeItem(
    nome: 'Cota de Emergência',
    descricao: 'Proteção modesta para aventureiros prevenidos.',
    icone: 'armadura',
  ),
  Slot.amuleto: NomeItem(
    nome: 'Amuleto de Bolso',
    descricao: 'Um pingente discreto que vibra perto de armadilhas.',
    icone: 'amuleto',
  ),
};

const List<String> _narracoesNadaPadrao = [
  'Sua magia faz um puf tímido e nada acontece.',
];

const ConteudoChefe _chefePadrao = ConteudoChefe(
  monstro: ConteudoMonstro(
    nome: 'Guardião do Porão',
    descricao: 'O vigia veterano que tranca a última porta da masmorra.',
    personalidade: 'teatral e obstinado',
    aparencia: AparenciaMonstro(
      corpo: CorpoMonstro.e,
      cor: CorMonstro.roxo,
      olhos: OlhosMonstro.angryRed,
      boca: BocaMonstro.closedFangs,
      bracos: BracosMonstro.d,
      pernas: PernasMonstro.c,
      chifres: ChifresMonstro.hornLarge,
    ),
    elemento: Elemento.sombra,
    fraqueza: Elemento.luz,
    falaEntrada: 'Ninguém passa pela última porta sem meu carimbo!',
    falaDerrota: 'Tudo bem... você ganhou o direito de sair.',
  ),
  falasFases: [
    'Ninguém passa pela última porta sem meu carimbo!',
    'Nada mal, mas agora vou levar este duelo a sério!',
    'Último ato! Mostre se merece mesmo sair desta masmorra!',
  ],
);

/// Implementação offline de [FonteConteudo] alimentada por `assets/fallback.json`.
///
/// Nunca lança exceções mesmo diante de JSON vazio ou corrompido, recorrendo a
/// padrões mínimos embutidos quando alguma seção está ausente ou inválida.
class FonteLocal implements FonteConteudo {
  /// Cria uma fonte local decodificando [jsonFallback] uma única vez e usando [rng].
  FonteLocal(String jsonFallback, Rng rng) : _rng = rng {
    final dados = _decodificarRaiz(jsonFallback);
    _monstros = _carregarMonstros(dados['monstros'], rng);
    _eventos = _carregarEventos(dados['eventos']);
    _itensPorSlot = _carregarItens(dados['itens']);
    _narracoesNada = _carregarNarracoesNada(dados['narracoes_feitico']);
    _chefes = _carregarChefes(dados['chefes'], rng);
  }

  /// Construtor de fábrica equivalente a [FonteLocal.new].
  factory FonteLocal.fromJsonString(String jsonFallback, Rng rng) =>
      FonteLocal(jsonFallback, rng);

  final Rng _rng;
  late final List<ConteudoMonstro> _monstros;
  late final List<ConteudoEvento> _eventos;
  late final Map<Slot, List<NomeItem>> _itensPorSlot;
  late final List<String> _narracoesNada;
  late final List<ConteudoChefe> _chefes;

  final Set<String> _monstrosUsados = <String>{};
  final Set<String> _eventosUsados = <String>{};

  @override
  Future<Andar> gerarAndar(ContextoAndar contexto) async {
    final indicesOrdenados = contexto.tiposDasSalas.keys.toList()..sort();
    final usadosNoAndar = <String>{};
    final salas = <ConteudoSala>[];

    for (final indice in indicesOrdenados) {
      final tipo = contexto.tiposDasSalas[indice];
      if (tipo == TipoSala.combate) {
        final monstro = _sortearMonstro(
          bloqueadosExternos: contexto.monstrosUsados,
          usadosNoAndar: usadosNoAndar,
        );
        salas.add(ConteudoSala(indice: indice, monstro: monstro));
      } else if (tipo == TipoSala.evento) {
        final evento = _sortearEvento();
        salas.add(ConteudoSala(indice: indice, evento: evento));
      }
    }

    return Andar(salas: List<ConteudoSala>.unmodifiable(salas));
  }

  @override
  Future<Veredito> julgarFeitico(ContextoFeitico contexto) async {
    return Veredito(
      interpretacao: 'Magia sem efeito na masmorra',
      efeito: EfeitoFeitico.nada,
      elemento: Elemento.nenhum,
      potencia: Potencia.fraca,
      criatividade: 1,
      narracao: _rng.escolher(_narracoesNada),
    );
  }

  @override
  Future<NomeItem> batizarItem(
    ItemSorteado item, {
    String tema = 'Masmorra Viva',
  }) async {
    final lista = _itensPorSlot[item.slot]!;
    final escolhido = _rng.escolher(lista);
    return escolhido.copyWith(efeitoEspecial: item.efeitoEspecial);
  }

  @override
  Future<ConteudoChefe> gerarChefe(ResumoPartida resumo) async {
    return _rng.escolher(_chefes);
  }

  ConteudoMonstro _sortearMonstro({
    required List<String> bloqueadosExternos,
    required Set<String> usadosNoAndar,
  }) {
    final externos = bloqueadosExternos.toSet();
    var candidatos = _monstros
        .where(
          (m) =>
              !externos.contains(m.nome) &&
              !_monstrosUsados.contains(m.nome) &&
              !usadosNoAndar.contains(m.nome),
        )
        .toList();

    if (candidatos.isEmpty) {
      _monstrosUsados.clear();
      candidatos = _monstros
          .where(
            (m) =>
                !externos.contains(m.nome) && !usadosNoAndar.contains(m.nome),
          )
          .toList();
    }

    if (candidatos.isEmpty) {
      candidatos = _monstros
          .where((m) => !usadosNoAndar.contains(m.nome))
          .toList();
    }

    if (candidatos.isEmpty) {
      candidatos = _monstros;
    }

    final escolhido = _rng.escolher(candidatos);
    _monstrosUsados.add(escolhido.nome);
    usadosNoAndar.add(escolhido.nome);
    return escolhido;
  }

  ConteudoEvento _sortearEvento() {
    var candidatos = _eventos
        .where((e) => !_eventosUsados.contains(e.titulo))
        .toList();

    if (candidatos.isEmpty) {
      _eventosUsados.clear();
      candidatos = _eventos;
    }

    final escolhido = _rng.escolher(candidatos);
    _eventosUsados.add(escolhido.titulo);
    return escolhido;
  }

  static Map<String, dynamic> _decodificarRaiz(String jsonFallback) {
    if (jsonFallback.trim().isEmpty) {
      return const {};
    }
    try {
      final decodificado = jsonDecode(jsonFallback);
      if (decodificado is Map) {
        return Map<String, dynamic>.from(decodificado);
      }
    } catch (_) {
      // Silencioso por contrato: FonteLocal nunca lança exceção.
    }
    return const {};
  }

  static List<ConteudoMonstro> _carregarMonstros(Object? raw, Rng rng) {
    final resultado = <ConteudoMonstro>[];
    if (raw is List) {
      for (final entrada in raw) {
        if (entrada is Map) {
          final validado = validarMonstro(jsonEncode(entrada), rng: rng);
          if (validado.ehValido) {
            resultado.add(validado.valorObrigatorio);
          }
        }
      }
    }
    return resultado.isEmpty
        ? const [_monstroPadrao]
        : List.unmodifiable(resultado);
  }

  static List<ConteudoEvento> _carregarEventos(Object? raw) {
    final resultado = <ConteudoEvento>[];
    if (raw is List) {
      for (final entrada in raw) {
        if (entrada is Map) {
          final validado = validarEvento(jsonEncode(entrada));
          if (validado.ehValido) {
            resultado.add(validado.valorObrigatorio);
          }
        }
      }
    }
    return resultado.isEmpty
        ? const [_eventoPadrao]
        : List.unmodifiable(resultado);
  }

  static Map<Slot, List<NomeItem>> _carregarItens(Object? raw) {
    final mapaBruto = raw is Map
        ? Map<String, dynamic>.from(raw)
        : const <String, dynamic>{};
    final resultado = <Slot, List<NomeItem>>{};

    for (final slot in Slot.values) {
      final listaSlot = <NomeItem>[];
      final rawLista = mapaBruto[slot.name];
      if (rawLista is List) {
        for (final entrada in rawLista) {
          if (entrada is Map) {
            final validado = validarItemNome(
              jsonEncode(entrada),
              Raridade.comum,
            );
            if (validado.ehValido) {
              listaSlot.add(validado.valorObrigatorio);
            }
          }
        }
      }
      resultado[slot] = listaSlot.isEmpty
          ? <NomeItem>[_itensPadraoPorSlot[slot]!]
          : List<NomeItem>.unmodifiable(listaSlot);
    }

    return Map<Slot, List<NomeItem>>.unmodifiable(resultado);
  }

  static List<String> _carregarNarracoesNada(Object? raw) {
    final resultado = <String>[];
    if (raw is Map) {
      final rawNada = raw[EfeitoFeitico.nada.name];
      if (rawNada is List) {
        for (final item in rawNada) {
          if (item is String) {
            final limpo = item.trim();
            if (limpo.isNotEmpty) {
              resultado.add(limpo);
            }
          }
        }
      }
    }
    return resultado.isEmpty
        ? _narracoesNadaPadrao
        : List<String>.unmodifiable(resultado);
  }

  static List<ConteudoChefe> _carregarChefes(Object? raw, Rng rng) {
    final resultado = <ConteudoChefe>[];
    if (raw is List) {
      for (final entrada in raw) {
        if (entrada is Map) {
          final validado = validarChefe(jsonEncode(entrada), rng: rng);
          if (validado.ehValido) {
            resultado.add(validado.valorObrigatorio);
          }
        }
      }
    }
    return resultado.isEmpty
        ? const [_chefePadrao]
        : List.unmodifiable(resultado);
  }
}
