import 'dart:async';

import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/item.dart';
import 'package:masmorra_viva/game/modelos/sala.dart';
import 'package:masmorra_viva/ia/cliente_llm.dart';
import 'package:masmorra_viva/ia/config_ia.dart';
import 'package:masmorra_viva/ia/fonte_conteudo.dart';
import 'package:masmorra_viva/ia/fonte_local.dart';
import 'package:masmorra_viva/ia/log_ia.dart';
import 'package:masmorra_viva/ia/prompts.dart';
import 'package:masmorra_viva/ia/schemas.dart';
import 'package:masmorra_viva/ia/validador.dart';

/// Implementação remota de [FonteConteudo] com validação, timeout e fallback
/// automático para [FonteLocal].
class FonteRemota implements FonteConteudo {
  /// Cria uma fonte remota usando [cliente], fallback [local], telemetria [log]
  /// e tempo limite [timeout] por chamada.
  FonteRemota({
    required this._cliente,
    required this._local,
    required this._log,
    this._timeout = timeoutIa,
  });

  final ClienteLlm _cliente;
  final FonteLocal _local;
  final LogIa _log;
  final Duration _timeout;

  @override
  Future<Andar> gerarAndar(ContextoAndar contexto) {
    return _executar<Andar>(
      chamada: 'gerarAndar',
      prompt: promptAndar(contexto),
      nomeSchema: 'andar',
      schema: schemaAndar,
      temperatura: tempConteudo,
      validar: validarAndar,
      fallbackLocal: () => _local.gerarAndar(contexto),
      posProcessar: (andar) => _reconciliarSalasAndar(andar, contexto),
    );
  }

  @override
  Future<Veredito> julgarFeitico(ContextoFeitico contexto) {
    return _executar<Veredito>(
      chamada: 'julgarFeitico',
      prompt: promptFeitico(contexto),
      nomeSchema: 'veredito',
      schema: schemaVeredito,
      temperatura: tempFeitico,
      validar: validarVeredito,
      fallbackLocal: () => _local.julgarFeitico(contexto),
    );
  }

  @override
  Future<NomeItem> batizarItem(
    ItemSorteado item, {
    String tema = 'Masmorra Viva',
  }) {
    return _executar<NomeItem>(
      chamada: 'batizarItem',
      prompt: promptItem(item, tema),
      nomeSchema: 'item_nome',
      schema: schemaItemNome,
      temperatura: tempConteudo,
      validar: (cru) => validarItemNome(cru, item.raridade),
      fallbackLocal: () => _local.batizarItem(item, tema: tema),
    );
  }

  @override
  Future<ConteudoChefe> gerarChefe(ResumoPartida resumo) {
    return _executar<ConteudoChefe>(
      chamada: 'gerarChefe',
      prompt: promptChefe(resumo),
      nomeSchema: 'chefe',
      schema: schemaChefe,
      temperatura: tempConteudo,
      validar: validarChefe,
      fallbackLocal: () => _local.gerarChefe(resumo),
    );
  }

  Future<T> _executar<T>({
    required String chamada,
    required String prompt,
    required String nomeSchema,
    required Map<String, Object?> schema,
    required double temperatura,
    required ResultadoValidacao<T> Function(String cru) validar,
    required Future<T> Function() fallbackLocal,
    Future<T> Function(T valor)? posProcessar,
  }) async {
    final cronometro = Stopwatch()..start();
    try {
      final resposta = await _cliente
          .gerarJson(
            sistema: promptSistema,
            prompt: prompt,
            nomeSchema: nomeSchema,
            schema: schema,
            temperatura: temperatura,
          )
          .timeout(_timeout);

      final validado = validar(resposta);
      if (!validado.ehValido) {
        cronometro.stop();
        _log.registrar(
          chamada: chamada,
          ms: cronometro.elapsedMilliseconds,
          origem: OrigemIa.local,
          fallback: true,
          motivo: 'json_invalido',
        );
        return await fallbackLocal();
      }

      final resultado = posProcessar != null
          ? await posProcessar(validado.valorObrigatorio)
          : validado.valorObrigatorio;
      cronometro.stop();
      _log.registrar(
        chamada: chamada,
        ms: cronometro.elapsedMilliseconds,
        origem: OrigemIa.remota,
        fallback: false,
      );
      return resultado;
    } on TimeoutException {
      cronometro.stop();
      _log.registrar(
        chamada: chamada,
        ms: cronometro.elapsedMilliseconds,
        origem: OrigemIa.local,
        fallback: true,
        motivo: 'timeout',
      );
      return await fallbackLocal();
    } on ErroLlm {
      cronometro.stop();
      _log.registrar(
        chamada: chamada,
        ms: cronometro.elapsedMilliseconds,
        origem: OrigemIa.local,
        fallback: true,
        motivo: 'erro_llm',
      );
      return await fallbackLocal();
    } catch (_) {
      cronometro.stop();
      _log.registrar(
        chamada: chamada,
        ms: cronometro.elapsedMilliseconds,
        origem: OrigemIa.local,
        fallback: true,
        motivo: 'erro_inesperado',
      );
      return await fallbackLocal();
    }
  }

  Future<Andar> _reconciliarSalasAndar(
    Andar validado,
    ContextoAndar contexto,
  ) async {
    final indicesObrigatorios =
        contexto.tiposDasSalas.entries
            .where(
              (e) => e.value == TipoSala.combate || e.value == TipoSala.evento,
            )
            .map((e) => e.key)
            .toList()
          ..sort();

    final faltantes = <int, TipoSala>{};
    final monstrosPresentes = <String>[];

    for (final indice in indicesObrigatorios) {
      final tipo = contexto.tiposDasSalas[indice]!;
      final sala = validado.salaNoIndice(indice);
      if (tipo == TipoSala.combate) {
        if (sala?.monstro != null) {
          monstrosPresentes.add(sala!.monstro!.nome);
        } else {
          faltantes[indice] = tipo;
        }
      } else if (tipo == TipoSala.evento) {
        if (sala?.evento == null) {
          faltantes[indice] = tipo;
        }
      }
    }

    Andar? complementoLocal;
    if (faltantes.isNotEmpty) {
      complementoLocal = await _local.gerarAndar(
        ContextoAndar(
          andar: contexto.andar,
          tema: contexto.tema,
          monstrosUsados: <String>[
            ...contexto.monstrosUsados,
            ...monstrosPresentes,
          ],
          tiposDasSalas: faltantes,
        ),
      );
    }

    final salasFinais = <ConteudoSala>[];
    for (final indice in indicesObrigatorios) {
      final tipo = contexto.tiposDasSalas[indice]!;
      final salaRemota = validado.salaNoIndice(indice);
      if (tipo == TipoSala.combate) {
        final monstro =
            salaRemota?.monstro ??
            complementoLocal!.salaNoIndice(indice)!.monstro!;
        salasFinais.add(ConteudoSala(indice: indice, monstro: monstro));
      } else if (tipo == TipoSala.evento) {
        final evento =
            salaRemota?.evento ??
            complementoLocal!.salaNoIndice(indice)!.evento!;
        salasFinais.add(ConteudoSala(indice: indice, evento: evento));
      }
    }

    return Andar(salas: List<ConteudoSala>.unmodifiable(salasFinais));
  }
}
