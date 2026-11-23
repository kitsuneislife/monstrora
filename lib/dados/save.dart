import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masmorra_viva/game/modelos/meta.dart';
import 'package:masmorra_viva/game/modelos/partida.dart';
import 'package:masmorra_viva/game/resumo.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pacote completo da partida em andamento persistida em disco.
class PartidaSalva {
  /// Cria o snapshot salvo de [partida] e dos [feiticos] lançados até aqui.
  const PartidaSalva({required this.partida, this.feiticos = const []});

  /// Estado serializável da partida em curso.
  final Partida partida;

  /// Feitiços livres lançados durante a partida para cálculo de recorde no Fim.
  final List<FeiticoRegistrado> feiticos;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PartidaSalva &&
          runtimeType == other.runtimeType &&
          partida == other.partida &&
          _listasIguais(feiticos, other.feiticos);

  @override
  int get hashCode => Object.hash(partida, Object.hashAll(feiticos));
}

/// Camada de persistência local da meta e da partida ativa sobre `shared_preferences`.
class Save {
  /// Cria uma instância de [Save] apoiada em [_prefs].
  const Save(this._prefs);

  /// Chave oficial da meta-progressão persistida.
  static const String chaveMeta = 'meta_v1';

  /// Chave oficial da partida em andamento persistida.
  static const String chavePartida = 'partida_v1';

  /// Versão atual do formato JSON gravado por esta versão do app.
  static const int versaoAtual = 1;

  final SharedPreferences _prefs;

  /// Abre a instância padrão de [SharedPreferences] e retorna um [Save] pronto.
  static Future<Save> abrir() async {
    return Save(await SharedPreferences.getInstance());
  }

  /// Persiste [meta] em [chaveMeta] com o campo `versao`.
  Future<void> salvarMeta(Meta meta) async {
    final payload = <String, dynamic>{'versao': versaoAtual, ...meta.toJson()};
    await _prefs.setString(chaveMeta, jsonEncode(payload));
  }

  /// Lê [chaveMeta] de forma tolerante sem nunca apagar os dados da meta.
  Meta carregarMeta() {
    final bruto = _prefs.getString(chaveMeta);
    if (bruto == null || bruto.trim().isEmpty) {
      return const Meta.inicial();
    }

    final mapa = _decodificarMapa(bruto);
    if (mapa == null) {
      return const Meta.inicial();
    }

    try {
      return Meta.fromJson(mapa);
    } catch (_) {
      return _parsearMetaDefensivo(mapa);
    }
  }

  /// Salva [partida] e [feiticos] em [chavePartida]; apaga se já estiver terminada.
  Future<void> salvarPartida(
    Partida partida, {
    List<FeiticoRegistrado> feiticos = const [],
  }) async {
    if (partida.terminada) {
      await apagarPartida();
      return;
    }

    final payload = <String, dynamic>{
      'versao': versaoAtual,
      ...partida.toJson(),
      'feiticosRegistrados': [for (final f in feiticos) f.toJson()],
    };
    await _prefs.setString(chavePartida, jsonEncode(payload));
  }

  /// Lê de forma síncrona a partida salva válida, sem alterar o armazenamento.
  PartidaSalva? lerPartidaSalva() {
    return _parsearPartidaSalva(_prefs.getString(chavePartida));
  }

  /// Carrega a partida salva e seus feitiços; descarta em versão desconhecida.
  Future<PartidaSalva?> carregarPartidaComFeiticos() async {
    final bruto = _prefs.getString(chavePartida);
    if (bruto == null) {
      return null;
    }

    final salva = _parsearPartidaSalva(bruto);
    if (salva == null) {
      await _prefs.remove(chavePartida);
      return null;
    }
    return salva;
  }

  /// Carrega apenas a [Partida] salva, descartando em caso de versão desconhecida.
  Future<Partida?> carregarPartida() async {
    return (await carregarPartidaComFeiticos())?.partida;
  }

  /// Remove a partida salva em [chavePartida] mantendo a meta intacta.
  Future<void> apagarPartida() async {
    await _prefs.remove(chavePartida);
  }

  PartidaSalva? _parsearPartidaSalva(String? bruto) {
    if (bruto == null || bruto.trim().isEmpty) {
      return null;
    }
    final mapa = _decodificarMapa(bruto);
    if (mapa == null) {
      return null;
    }

    final versao = (mapa['versao'] as num?)?.toInt();
    if (versao != versaoAtual) {
      return null;
    }

    try {
      final partida = Partida.fromJson(mapa);
      if (partida.terminada) {
        return null;
      }
      final feiticos = _parsearFeiticos(mapa['feiticosRegistrados']);
      return PartidaSalva(partida: partida, feiticos: feiticos);
    } catch (_) {
      return null;
    }
  }

  List<FeiticoRegistrado> _parsearFeiticos(Object? bruto) {
    if (bruto is! List) {
      return const [];
    }
    final lista = <FeiticoRegistrado>[];
    for (final item in bruto) {
      if (item is Map) {
        try {
          lista.add(
            FeiticoRegistrado.fromJson(Map<String, dynamic>.from(item)),
          );
        } catch (_) {}
      }
    }
    return List<FeiticoRegistrado>.unmodifiable(lista);
  }

  Meta _parsearMetaDefensivo(Map<String, dynamic> mapa) {
    final ouro = (mapa['ouro'] as num?)?.toInt() ?? 0;

    final niveis = <Melhoria, int>{};
    final rawNiveis = mapa['niveisMelhorias'];
    if (rawNiveis is Map) {
      for (final entrada in rawNiveis.entries) {
        final key = entrada.key;
        final val = entrada.value;
        if (key is! String || val is! num) {
          continue;
        }
        final melhoria = _enumPorNome(Melhoria.values, key);
        if (melhoria != null) {
          niveis[melhoria] = val.toInt();
        }
      }
    }

    final codex = <EntradaCodex>[];
    final rawCodex = mapa['codex'];
    if (rawCodex is List) {
      for (final item in rawCodex) {
        if (item is Map) {
          try {
            codex.add(EntradaCodex.fromJson(Map<String, dynamic>.from(item)));
          } catch (_) {}
        }
      }
    }

    RecordeMeta recorde = const RecordeMeta();
    if (mapa['recorde'] is Map) {
      try {
        recorde = RecordeMeta.fromJson(
          Map<String, dynamic>.from(mapa['recorde'] as Map),
        );
      } catch (_) {}
    }

    ConfigJogo config = const ConfigJogo();
    if (mapa['config'] is Map) {
      try {
        config = ConfigJogo.fromJson(
          Map<String, dynamic>.from(mapa['config'] as Map),
        );
      } catch (_) {}
    }

    return Meta(
      ouro: ouro,
      niveisMelhorias: Map<Melhoria, int>.unmodifiable(niveis),
      codex: List<EntradaCodex>.unmodifiable(codex),
      recorde: recorde,
      config: config,
    );
  }

  Map<String, dynamic>? _decodificarMapa(String bruto) {
    try {
      final decodificado = jsonDecode(bruto);
      if (decodificado is Map) {
        return Map<String, dynamic>.from(decodificado);
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}

T? _enumPorNome<T extends Enum>(List<T> valores, String nome) {
  for (final valor in valores) {
    if (valor.name == nome) {
      return valor;
    }
  }
  return null;
}

bool _listasIguais<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Provider da instância ativa de [Save] (sobrescrito no `main` e em testes).
final saveProvider = Provider<Save?>((ref) => null);

/// Provider da meta carregada no boot antes da criação do `ProviderScope`.
final metaInicialProvider = Provider<Meta?>((ref) => null);

/// Provider da partida salva carregada no boot antes da criação do `ProviderScope`.
final partidaSalvaInicialProvider = Provider<PartidaSalva?>((ref) => null);
