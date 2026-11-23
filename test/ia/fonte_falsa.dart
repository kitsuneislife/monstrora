import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';

/// Implementação determinística de [FonteConteudo] para testes sem rede.
class FonteFalsa implements FonteConteudo {
  /// Cria uma fonte falsa com atrasos, respostas e erros opcionais.
  FonteFalsa({
    this.atraso = Duration.zero,
    this.atrasoAndar,
    this.atrasoFeitico,
    this.atrasoItem,
    this.atrasoChefe,
    this.erroAndar,
    this.erroFeitico,
    this.erroItem,
    this.erroChefe,
    this.aoGerarAndar,
    this.aoJulgarFeitico,
    this.aoBatizarItem,
    this.aoGerarChefe,
  });

  /// Atraso padrão aplicado às chamadas quando não houver atraso específico.
  final Duration atraso;

  /// Atraso opcional específico para [gerarAndar].
  final Duration? atrasoAndar;

  /// Atraso opcional específico para [julgarFeitico].
  final Duration? atrasoFeitico;

  /// Atraso opcional específico para [batizarItem].
  final Duration? atrasoItem;

  /// Atraso opcional específico para [gerarChefe].
  final Duration? atrasoChefe;

  /// Erro opcional lançado em [gerarAndar].
  final Object? erroAndar;

  /// Erro opcional lançado em [julgarFeitico].
  final Object? erroFeitico;

  /// Erro opcional lançado em [batizarItem].
  final Object? erroItem;

  /// Erro opcional lançado em [gerarChefe].
  final Object? erroChefe;

  /// Callback opcional para personalizar a resposta de [gerarAndar].
  final Future<Andar> Function(ContextoAndar contexto)? aoGerarAndar;

  /// Callback opcional para personalizar a resposta de [julgarFeitico].
  final Future<Veredito> Function(ContextoFeitico contexto)? aoJulgarFeitico;

  /// Callback opcional para personalizar a resposta de [batizarItem].
  final Future<NomeItem> Function(ItemSorteado item, String tema)?
  aoBatizarItem;

  /// Callback opcional para personalizar a resposta de [gerarChefe].
  final Future<ConteudoChefe> Function(ResumoPartida resumo)? aoGerarChefe;

  /// Histórico de chamadas recebidas por [gerarAndar].
  final List<ContextoAndar> chamadasAndar = [];

  /// Histórico de chamadas recebidas por [julgarFeitico].
  final List<ContextoFeitico> chamadasFeitico = [];

  /// Histórico de chamadas recebidas por [batizarItem].
  final List<ItemSorteado> chamadasItem = [];

  /// Histórico de chamadas recebidas por [gerarChefe].
  final List<ResumoPartida> chamadasChefe = [];

  /// Quantidade de vezes em que [gerarAndar] foi chamado para o [andar] dado.
  int chamadasParaAndar(int andar) =>
      chamadasAndar.where((c) => c.andar == andar).length;

  @override
  Future<Andar> gerarAndar(ContextoAndar contexto) async {
    chamadasAndar.add(contexto);
    await _aguardar(atrasoAndar ?? atraso);
    if (erroAndar != null) {
      throw erroAndar!;
    }
    if (aoGerarAndar != null) {
      return aoGerarAndar!(contexto);
    }

    final indices = contexto.tiposDasSalas.keys.toList()..sort();
    final salas = <ConteudoSala>[];
    for (final indice in indices) {
      final tipo = contexto.tiposDasSalas[indice];
      if (tipo == TipoSala.combate) {
        salas.add(
          ConteudoSala(
            indice: indice,
            monstro: _monstroPadrao(contexto.andar, indice),
          ),
        );
      } else if (tipo == TipoSala.evento) {
        salas.add(
          ConteudoSala(
            indice: indice,
            evento: _eventoPadrao(contexto.andar, indice),
          ),
        );
      }
    }
    return Andar(salas: List<ConteudoSala>.unmodifiable(salas));
  }

  @override
  Future<Veredito> julgarFeitico(ContextoFeitico contexto) async {
    chamadasFeitico.add(contexto);
    await _aguardar(atrasoFeitico ?? atraso);
    if (erroFeitico != null) {
      throw erroFeitico!;
    }
    if (aoJulgarFeitico != null) {
      return aoJulgarFeitico!(contexto);
    }

    return const Veredito(
      interpretacao: 'Rajada arcana simples contra o alvo.',
      efeito: EfeitoFeitico.dano,
      elemento: Elemento.fogo,
      potencia: Potencia.media,
      criatividade: 3,
      narracao: 'Uma faísca certeira acerta o monstro e o faz recuar.',
    );
  }

  @override
  Future<NomeItem> batizarItem(
    ItemSorteado item, {
    String tema = 'Masmorra Viva',
  }) async {
    chamadasItem.add(item);
    await _aguardar(atrasoItem ?? atraso);
    if (erroItem != null) {
      throw erroItem!;
    }
    if (aoBatizarItem != null) {
      return aoBatizarItem!(item, tema);
    }

    final icone = switch (item.slot) {
      Slot.arma => IconeItem.espada.name,
      Slot.armadura => IconeItem.armadura.name,
      Slot.amuleto => IconeItem.amuleto.name,
    };
    final nome = switch (item.slot) {
      Slot.arma => 'Espada de Teste',
      Slot.armadura => 'Armadura de Teste',
      Slot.amuleto => 'Amuleto de Teste',
    };
    final efeito =
        item.raridade == Raridade.epico || item.raridade == Raridade.lendario
        ? item.efeitoEspecial
        : EfeitoItem.nenhum;

    return NomeItem(
      nome: nome,
      descricao: 'Equipamento confiável forjado para validar a masmorra.',
      efeitoEspecial: efeito,
      icone: icone,
    );
  }

  @override
  Future<ConteudoChefe> gerarChefe(ResumoPartida resumo) async {
    chamadasChefe.add(resumo);
    await _aguardar(atrasoChefe ?? atraso);
    if (erroChefe != null) {
      throw erroChefe!;
    }
    if (aoGerarChefe != null) {
      return aoGerarChefe!(resumo);
    }

    return const ConteudoChefe(
      monstro: ConteudoMonstro(
        nome: 'Arquivista das Cinzas',
        descricao: 'Guardião meticuloso que anota cada passo dos invasores.',
        personalidade: 'teatral e exigente',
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
        falaEntrada: 'Chegou a hora de conferir sua ficha completa.',
        falaDerrota: 'Impossível! O protocolo não previa isso.',
      ),
      falasFases: [
        'Vamos começar pela revisão do primeiro corredor.',
        'Impressionante, mas ainda tenho carimbos mais pesados.',
        'Última página! Agora vou encerrar este capítulo.',
      ],
    );
  }

  Future<void> _aguardar(Duration duracao) async {
    if (duracao > Duration.zero) {
      await Future<void>.delayed(duracao);
    }
  }

  ConteudoMonstro _monstroPadrao(int andar, int indice) {
    return ConteudoMonstro(
      nome: 'Goblin $andar-$indice',
      descricao: 'Sentinela rabugento que vigia a sala com um lampião.',
      personalidade: 'desconfiado e barulhento',
      aparencia: const AparenciaMonstro(
        corpo: CorpoMonstro.a,
        cor: CorMonstro.verde,
        olhos: OlhosMonstro.angryGreen,
        boca: BocaMonstro.closedTeeth,
        bracos: BracosMonstro.a,
        pernas: PernasMonstro.a,
        chifres: ChifresMonstro.ear,
      ),
      elemento: Elemento.terra,
      fraqueza: Elemento.fogo,
      falaEntrada: 'Ei, quem deixou você passar por aqui?',
      falaDerrota: 'Tudo bem, eu nem gostava desse turno mesmo.',
    );
  }

  ConteudoEvento _eventoPadrao(int andar, int indice) {
    return ConteudoEvento(
      titulo: 'Fonte Estranha $andar-$indice',
      texto: 'Uma fonte borbulhante brilha no centro da sala.',
      opcoes: const [
        OpcaoEvento(
          rotulo: 'Beber um gole',
          resultado: 'A água morna renova seu fôlego rapidamente.',
          efeito: EfeitoEvento.cura,
          intensidade: Intensidade.media,
        ),
        OpcaoEvento(
          rotulo: 'Pescar moedas',
          resultado: 'Você recolhe algumas moedas brilhantes do fundo.',
          efeito: EfeitoEvento.ganhaOuro,
          intensidade: Intensidade.leve,
        ),
        OpcaoEvento(
          rotulo: 'Seguir em frente',
          resultado: 'Você observa a fonte por um instante e continua.',
          efeito: EfeitoEvento.nada,
          intensidade: Intensidade.leve,
        ),
      ],
    );
  }
}
