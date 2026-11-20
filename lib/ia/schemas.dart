import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';

List<String> _nomesEnum<T extends Enum>(Iterable<T> valores) =>
    valores.map((e) => e.name).toList(growable: false);

Map<String, Object?> _objeto(
  Map<String, Object?> properties, {
  String? description,
}) => <String, Object?>{
  'type': 'object',
  'description': ?description,
  'additionalProperties': false,
  'required': properties.keys.toList(growable: false),
  'properties': properties,
};

Map<String, Object?> _texto(String description) => <String, Object?>{
  'type': 'string',
  'description': description,
};

Map<String, Object?> _enumTexto(List<String> valores, {String? description}) =>
    <String, Object?>{
      'type': 'string',
      'description': ?description,
      'enum': valores,
    };

final Map<String, Object?> _schemaElemento = _enumTexto(
  _nomesEnum(Elemento.values),
  description: 'Elemento dominante.',
);

final Map<String, Object?> _schemaFraqueza = _enumTexto(
  _nomesEnum(Elemento.values.where((e) => e != Elemento.nenhum)),
  description: 'Fraqueza elemental (diferente do elemento principal).',
);

final Map<String, Object?> _schemaAparencia = _objeto(<String, Object?>{
  'corpo': _enumTexto(
    _nomesEnum(CorpoMonstro.values),
    description: 'Formato do corpo do monstro.',
  ),
  'cor': _enumTexto(
    _nomesEnum(CorMonstro.values),
    description: 'Cor predominante das partes do monstro.',
  ),
  'olhos': _enumTexto(
    _nomesEnum(OlhosMonstro.values),
    description: 'Estilo dos olhos do monstro.',
  ),
  'boca': _enumTexto(
    _nomesEnum(BocaMonstro.values),
    description: 'Estilo da boca do monstro.',
  ),
  'bracos': _enumTexto(
    _nomesEnum(BracosMonstro.values),
    description: 'Estilo dos braços do monstro.',
  ),
  'pernas': _enumTexto(
    _nomesEnum(PernasMonstro.values),
    description: 'Estilo das pernas do monstro.',
  ),
  'chifres': _enumTexto(
    _nomesEnum(ChifresMonstro.values),
    description: 'Chifres ou ornamentos de cabeça.',
  ),
}, description: 'Combinação de peças visuais do monstro.');

/// JSON Schema estrito para geração de um monstro.
final Map<String, Object?> schemaMonstro = _objeto(<String, Object?>{
  'nome': _texto('Nome do monstro em PT-BR (máximo 30 caracteres).'),
  'descricao': _texto('Descrição breve do encontro (máximo 100 caracteres).'),
  'personalidade': _texto('Traço de personalidade (máximo 40 caracteres).'),
  'aparencia': _schemaAparencia,
  'elemento': _schemaElemento,
  'fraqueza': _schemaFraqueza,
  'fala_entrada': _texto(
    'Fala do monstro ao iniciar o combate (máximo 80 caracteres).',
  ),
  'fala_derrota': _texto(
    'Fala do monstro ao ser derrotado (máximo 80 caracteres).',
  ),
}, description: 'Monstro gerado para uma sala de combate.');

/// JSON Schema estrito para geração de um evento narrativo com 3 opções.
final Map<String, Object?> schemaEvento = _objeto(<String, Object?>{
  'titulo': _texto('Título do evento em PT-BR (máximo 40 caracteres).'),
  'texto': _texto('Texto narrativo do evento (máximo 220 caracteres).'),
  'opcoes': <String, Object?>{
    'type': 'array',
    'description': 'Lista com exatamente 3 opções de escolha.',
    'items': _objeto(<String, Object?>{
      'rotulo': _texto('Texto do botão da opção (máximo 30 caracteres).'),
      'resultado': _texto(
        'Texto narrativo após escolher a opção (máximo 140 caracteres).',
      ),
      'efeito': _enumTexto(
        _nomesEnum(EfeitoEvento.values),
        description: 'Efeito mecânico aplicado pela opção.',
      ),
      'intensidade': _enumTexto(
        _nomesEnum(Intensidade.values),
        description: 'Intensidade do efeito da opção.',
      ),
    }),
  },
}, description: 'Evento narrativo de uma sala.');

/// JSON Schema estrito para geração do conteúdo de um andar.
final Map<String, Object?> schemaAndar = _objeto(<String, Object?>{
  'salas': <String, Object?>{
    'type': 'array',
    'description': 'Conteúdos das salas de combate e evento do andar.',
    'items': _objeto(<String, Object?>{
      'indice': <String, Object?>{
        'type': 'integer',
        'description': 'Índice da sala no andar.',
      },
      'monstro': <String, Object?>{
        'description':
            'Monstro da sala de combate, ou null se não for combate.',
        'anyOf': <Object?>[
          schemaMonstro,
          <String, Object?>{'type': 'null'},
        ],
      },
      'evento': <String, Object?>{
        'description': 'Evento da sala de evento, ou null se não for evento.',
        'anyOf': <Object?>[
          schemaEvento,
          <String, Object?>{'type': 'null'},
        ],
      },
    }),
  },
}, description: 'Conteúdo gerado para as salas de um andar.');

/// JSON Schema estrito para julgamento de um feitiço livre.
final Map<String, Object?> schemaVeredito = _objeto(<String, Object?>{
  'interpretacao': _texto('Resumo da ação do jogador (máximo 60 caracteres).'),
  'efeito': _enumTexto(
    _nomesEnum(EfeitoFeitico.values),
    description: 'Categoria de efeito produzida pelo feitiço.',
  ),
  'elemento': _enumTexto(
    _nomesEnum(Elemento.values),
    description: 'Elemento da magia conjurada.',
  ),
  'potencia': _enumTexto(
    _nomesEnum(Potencia.values),
    description: 'Faixa de força atribuída ao feitiço.',
  ),
  'criatividade': <String, Object?>{
    'type': 'integer',
    'description': 'Nota de criatividade de 1 a 5 (inteiro entre 1 e 5).',
  },
  'narracao': _texto(
    'Narração espirituosa em PT-BR do resultado (máximo 160 caracteres).',
  ),
}, description: 'Veredito qualitativo de um feitiço livre.');

/// JSON Schema estrito para batismo narrativo de um item sorteado.
final Map<String, Object?> schemaItemNome = _objeto(<String, Object?>{
  'nome': _texto('Nome do item em PT-BR (máximo 30 caracteres).'),
  'descricao': _texto('Descrição curta do item (máximo 100 caracteres).'),
  'efeito': _enumTexto(
    _nomesEnum(EfeitoItem.values),
    description: 'Efeito especial sugerido para o item.',
  ),
  'icone': _enumTexto(
    _nomesEnum(IconeItem.values),
    description: 'Identificador do ícone SVG do item.',
  ),
}, description: 'Nome, descrição, efeito e ícone de um item.');

/// JSON Schema estrito para geração do chefe final e suas 3 falas de fase.
final Map<String, Object?> schemaChefe = _objeto(<String, Object?>{
  'nome': _texto('Nome do chefe em PT-BR (máximo 30 caracteres).'),
  'descricao': _texto('Descrição breve do chefe (máximo 100 caracteres).'),
  'personalidade': _texto('Traço de personalidade (máximo 40 caracteres).'),
  'aparencia': _schemaAparencia,
  'elemento': _schemaElemento,
  'fraqueza': _schemaFraqueza,
  'falas': <String, Object?>{
    'type': 'array',
    'description': 'Lista com exatamente 3 falas de fase (cada uma com máximo 100 caracteres).',
    'items': _texto('Fala de uma fase do chefe (máximo 100 caracteres).'),
  },
  'fala_derrota': _texto(
    'Fala do chefe ao ser derrotado (máximo 100 caracteres).',
  ),
}, description: 'Chefe final da masmorra.');
