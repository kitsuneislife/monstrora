import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/partes_monstro.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';
import 'package:masmorra_viva/ia/schemas.dart';

List<String> _enumNames<T extends Enum>(Iterable<T> values) =>
    values.map((e) => e.name).toList(growable: false);

void _verificarModoEstrito(Object? no, String caminho) {
  if (no is List<Object?>) {
    for (var i = 0; i < no.length; i++) {
      _verificarModoEstrito(no[i], '$caminho[$i]');
    }
    return;
  }

  if (no is! Map<String, Object?>) {
    return;
  }

  if (no['type'] == 'object') {
    expect(
      no['additionalProperties'],
      isFalse,
      reason: '$caminho deve definir additionalProperties: false',
    );

    final properties = no['properties'];
    expect(
      properties,
      isA<Map<String, Object?>>(),
      reason: '$caminho deve definir properties',
    );

    final required = no['required'];
    expect(
      required,
      isA<List<Object?>>(),
      reason: '$caminho deve definir required',
    );

    final propKeys = (properties as Map<String, Object?>).keys.toSet();
    final reqList = (required as List<Object?>).cast<String>();
    expect(
      reqList.toSet(),
      equals(propKeys),
      reason: '$caminho.required deve conter todas as chaves de properties',
    );
    expect(
      reqList.length,
      equals(propKeys.length),
      reason: '$caminho.required não pode ter chaves duplicadas',
    );
  }

  final properties = no['properties'];
  if (properties is Map<String, Object?>) {
    for (final entry in properties.entries) {
      _verificarModoEstrito(entry.value, '$caminho.properties.${entry.key}');
    }
  }

  if (no.containsKey('items')) {
    _verificarModoEstrito(no['items'], '$caminho.items');
  }

  if (no.containsKey('anyOf')) {
    _verificarModoEstrito(no['anyOf'], '$caminho.anyOf');
  }
}

Map<String, Object?> _props(Map<String, Object?> schema) =>
    schema['properties']! as Map<String, Object?>;

List<Object?> _enumDe(Map<String, Object?> prop) =>
    prop['enum']! as List<Object?>;

void _verificarEnumsMonstro(Map<String, Object?> schema, String prefixo) {
  final props = _props(schema);
  final aparenciaProps = _props(props['aparencia']! as Map<String, Object?>);

  expect(
    _enumDe(aparenciaProps['corpo']! as Map<String, Object?>),
    equals(_enumNames(CorpoMonstro.values)),
    reason: '$prefixo.aparencia.corpo',
  );
  expect(
    _enumDe(aparenciaProps['cor']! as Map<String, Object?>),
    equals(_enumNames(CorMonstro.values)),
    reason: '$prefixo.aparencia.cor',
  );
  expect(
    _enumDe(aparenciaProps['olhos']! as Map<String, Object?>),
    equals(_enumNames(OlhosMonstro.values)),
    reason: '$prefixo.aparencia.olhos',
  );
  expect(
    _enumDe(aparenciaProps['boca']! as Map<String, Object?>),
    equals(_enumNames(BocaMonstro.values)),
    reason: '$prefixo.aparencia.boca',
  );
  expect(
    _enumDe(aparenciaProps['bracos']! as Map<String, Object?>),
    equals(_enumNames(BracosMonstro.values)),
    reason: '$prefixo.aparencia.bracos',
  );
  expect(
    _enumDe(aparenciaProps['pernas']! as Map<String, Object?>),
    equals(_enumNames(PernasMonstro.values)),
    reason: '$prefixo.aparencia.pernas',
  );
  expect(
    _enumDe(aparenciaProps['chifres']! as Map<String, Object?>),
    equals(_enumNames(ChifresMonstro.values)),
    reason: '$prefixo.aparencia.chifres',
  );
  expect(
    _enumDe(props['elemento']! as Map<String, Object?>),
    equals(_enumNames(Elemento.values)),
    reason: '$prefixo.elemento',
  );
  expect(
    _enumDe(props['fraqueza']! as Map<String, Object?>),
    equals(_enumNames(Elemento.values.where((e) => e != Elemento.nenhum))),
    reason: '$prefixo.fraqueza',
  );
}

void _verificarEnumsEvento(Map<String, Object?> schema, String prefixo) {
  final props = _props(schema);
  final opcoes = props['opcoes']! as Map<String, Object?>;
  final opcaoSchema = opcoes['items']! as Map<String, Object?>;
  final opcaoProps = _props(opcaoSchema);

  expect(
    _enumDe(opcaoProps['efeito']! as Map<String, Object?>),
    equals(_enumNames(EfeitoEvento.values)),
    reason: '$prefixo.opcoes[].efeito',
  );
  expect(
    _enumDe(opcaoProps['intensidade']! as Map<String, Object?>),
    equals(_enumNames(Intensidade.values)),
    reason: '$prefixo.opcoes[].intensidade',
  );
}

void main() {
  group('schemas de IA', () {
    test('todos os objetos em todos os 6 schemas seguem modo estrito', () {
      final todos = <String, Map<String, Object?>>{
        'schemaMonstro': schemaMonstro,
        'schemaEvento': schemaEvento,
        'schemaAndar': schemaAndar,
        'schemaVeredito': schemaVeredito,
        'schemaItemNome': schemaItemNome,
        'schemaChefe': schemaChefe,
      };

      for (final entry in todos.entries) {
        _verificarModoEstrito(entry.value, entry.key);
      }
    });

    test('propriedades exatas de cada schema correspondem ao contrato', () {
      expect(
        _props(schemaMonstro).keys,
        containsAll(<String>[
          'nome',
          'descricao',
          'personalidade',
          'aparencia',
          'elemento',
          'fraqueza',
          'fala_entrada',
          'fala_derrota',
        ]),
      );
      expect(_props(schemaMonstro).length, equals(8));

      expect(
        _props(schemaEvento).keys,
        containsAll(<String>['titulo', 'texto', 'opcoes']),
      );
      expect(_props(schemaEvento).length, equals(3));

      expect(_props(schemaAndar).keys, equals(<String>['salas']));
      final salaProps = _props(
        (_props(schemaAndar)['salas']! as Map<String, Object?>)['items']!
            as Map<String, Object?>,
      );
      expect(
        salaProps.keys,
        containsAll(<String>['indice', 'monstro', 'evento']),
      );
      expect(salaProps.length, equals(3));

      expect(
        _props(schemaVeredito).keys,
        containsAll(<String>[
          'interpretacao',
          'efeito',
          'elemento',
          'potencia',
          'criatividade',
          'narracao',
        ]),
      );
      expect(_props(schemaVeredito).length, equals(6));

      expect(
        _props(schemaItemNome).keys,
        containsAll(<String>['nome', 'descricao', 'efeito', 'icone']),
      );
      expect(_props(schemaItemNome).length, equals(4));

      expect(
        _props(schemaChefe).keys,
        containsAll(<String>[
          'nome',
          'descricao',
          'personalidade',
          'aparencia',
          'elemento',
          'fraqueza',
          'falas',
          'fala_derrota',
        ]),
      );
      expect(_props(schemaChefe).length, equals(8));
    });

    test('todos os enums dos schemas batem exatamente com os enums Dart', () {
      _verificarEnumsMonstro(schemaMonstro, 'schemaMonstro');
      _verificarEnumsMonstro(schemaChefe, 'schemaChefe');
      _verificarEnumsEvento(schemaEvento, 'schemaEvento');

      final salaProps = _props(
        (_props(schemaAndar)['salas']! as Map<String, Object?>)['items']!
            as Map<String, Object?>,
      );
      final monstroAnyOf =
          (salaProps['monstro']! as Map<String, Object?>)['anyOf']!
              as List<Object?>;
      final eventoAnyOf =
          (salaProps['evento']! as Map<String, Object?>)['anyOf']!
              as List<Object?>;
      _verificarEnumsMonstro(
        monstroAnyOf.first! as Map<String, Object?>,
        'schemaAndar.salas[].monstro',
      );
      _verificarEnumsEvento(
        eventoAnyOf.first! as Map<String, Object?>,
        'schemaAndar.salas[].evento',
      );

      final vereditoProps = _props(schemaVeredito);
      expect(
        _enumDe(vereditoProps['efeito']! as Map<String, Object?>),
        equals(_enumNames(EfeitoFeitico.values)),
      );
      expect(
        _enumDe(vereditoProps['elemento']! as Map<String, Object?>),
        equals(_enumNames(Elemento.values)),
      );
      expect(
        _enumDe(vereditoProps['potencia']! as Map<String, Object?>),
        equals(_enumNames(Potencia.values)),
      );

      final itemProps = _props(schemaItemNome);
      expect(
        _enumDe(itemProps['efeito']! as Map<String, Object?>),
        equals(_enumNames(EfeitoItem.values)),
      );
      expect(
        _enumDe(itemProps['icone']! as Map<String, Object?>),
        equals(_enumNames(IconeItem.values)),
      );
    });
  });
}
