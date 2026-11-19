/// Espaços de equipamento do herói.
enum Slot { arma, armadura, amuleto }

/// Níveis de raridade de itens encontrados na masmorra.
enum Raridade { comum, incomum, raro, epico, lendario }

/// Efeitos especiais passivos ou de acerto presentes em itens épicos/lendários.
enum EfeitoItem {
  queimar,
  congelar,
  rouboVida,
  espinhos,
  sorte,
  segundaChance,
  nenhum,
}

/// Resultado numérico de um sorteio de loot antes de ser batizado com nome e ícone.
class ItemSorteado {
  /// Cria um item sorteado com [slot], [raridade], [bonus] e [efeitoEspecial].
  const ItemSorteado({
    required this.slot,
    required this.raridade,
    required this.bonus,
    this.efeitoEspecial = EfeitoItem.nenhum,
  });

  /// Reconstrói [ItemSorteado] a partir de JSON.
  factory ItemSorteado.fromJson(Map<String, dynamic> json) {
    return ItemSorteado(
      slot: Slot.values.byName(json['slot'] as String),
      raridade: Raridade.values.byName(json['raridade'] as String),
      bonus: (json['bonus'] as num).toInt(),
      efeitoEspecial: EfeitoItem.values.byName(
        json['efeitoEspecial'] as String? ?? EfeitoItem.nenhum.name,
      ),
    );
  }

  /// Slot em que o item pode ser equipado.
  final Slot slot;

  /// Raridade sorteada para o item.
  final Raridade raridade;

  /// Bônus numérico concedido ao atributo correspondente ao [slot].
  final int bonus;

  /// Efeito especial associado ao item.
  final EfeitoItem efeitoEspecial;

  /// Retorna uma cópia com os campos informados alterados.
  ItemSorteado copyWith({
    Slot? slot,
    Raridade? raridade,
    int? bonus,
    EfeitoItem? efeitoEspecial,
  }) {
    return ItemSorteado(
      slot: slot ?? this.slot,
      raridade: raridade ?? this.raridade,
      bonus: bonus ?? this.bonus,
      efeitoEspecial: efeitoEspecial ?? this.efeitoEspecial,
    );
  }

  /// Converte este item sorteado para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'slot': slot.name,
    'raridade': raridade.name,
    'bonus': bonus,
    'efeitoEspecial': efeitoEspecial.name,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemSorteado &&
          runtimeType == other.runtimeType &&
          slot == other.slot &&
          raridade == other.raridade &&
          bonus == other.bonus &&
          efeitoEspecial == other.efeitoEspecial;

  @override
  int get hashCode => Object.hash(slot, raridade, bonus, efeitoEspecial);
}

/// Item completo com identidade, estatísticas e descrição narrativa.
class Item {
  /// Cria um item completo e imutável.
  const Item({
    required this.id,
    required this.slot,
    required this.raridade,
    required this.bonus,
    this.efeitoEspecial = EfeitoItem.nenhum,
    required this.nome,
    required this.descricao,
    required this.icone,
  });

  /// Reconstrói [Item] a partir de JSON.
  factory Item.fromJson(Map<String, dynamic> json) {
    return Item(
      id: json['id'] as String,
      slot: Slot.values.byName(json['slot'] as String),
      raridade: Raridade.values.byName(json['raridade'] as String),
      bonus: (json['bonus'] as num).toInt(),
      efeitoEspecial: EfeitoItem.values.byName(
        json['efeitoEspecial'] as String? ?? EfeitoItem.nenhum.name,
      ),
      nome: json['nome'] as String,
      descricao: json['descricao'] as String,
      icone: json['icone'] as String,
    );
  }

  /// Identificador único do item.
  final String id;

  /// Slot onde o item é equipado.
  final Slot slot;

  /// Raridade do item.
  final Raridade raridade;

  /// Bônus de ATQ (arma), DEF (armadura) ou PV base×multiplicador (amuleto).
  final int bonus;

  /// Efeito especial aplicado durante a partida.
  final EfeitoItem efeitoEspecial;

  /// Nome de exibição do item.
  final String nome;

  /// Descrição curta do item.
  final String descricao;

  /// Identificador do ícone SVG associado.
  final String icone;

  /// Retorna uma cópia com os campos informados alterados.
  Item copyWith({
    String? id,
    Slot? slot,
    Raridade? raridade,
    int? bonus,
    EfeitoItem? efeitoEspecial,
    String? nome,
    String? descricao,
    String? icone,
  }) {
    return Item(
      id: id ?? this.id,
      slot: slot ?? this.slot,
      raridade: raridade ?? this.raridade,
      bonus: bonus ?? this.bonus,
      efeitoEspecial: efeitoEspecial ?? this.efeitoEspecial,
      nome: nome ?? this.nome,
      descricao: descricao ?? this.descricao,
      icone: icone ?? this.icone,
    );
  }

  /// Converte este item para um mapa JSON.
  Map<String, dynamic> toJson() => {
    'id': id,
    'slot': slot.name,
    'raridade': raridade.name,
    'bonus': bonus,
    'efeitoEspecial': efeitoEspecial.name,
    'nome': nome,
    'descricao': descricao,
    'icone': icone,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Item &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          slot == other.slot &&
          raridade == other.raridade &&
          bonus == other.bonus &&
          efeitoEspecial == other.efeitoEspecial &&
          nome == other.nome &&
          descricao == other.descricao &&
          icone == other.icone;

  @override
  int get hashCode => Object.hash(
    id,
    slot,
    raridade,
    bonus,
    efeitoEspecial,
    nome,
    descricao,
    icone,
  );
}
