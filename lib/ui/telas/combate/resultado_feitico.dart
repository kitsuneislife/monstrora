import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/game/feitico.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/modelos/status.dart';
import 'package:masmorra_viva/ui/jogo/estrelas.dart';
import 'package:masmorra_viva/ui/jogo/texto_maquina.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:material_ui/material_ui.dart';

/// Corpo da folha roxa exibindo o resultado validado de um Feitiço Livre.
class ResultadoFeiticoView extends StatelessWidget {
  /// Cria a exibição de [resultado] com ação [onContinuar].
  const ResultadoFeiticoView({
    super.key,
    required this.resultado,
    required this.onContinuar,
  });

  /// Resultado completo devolvido pelo motor de feitiço.
  final ResultadoFeitico resultado;

  /// Callback executado ao tocar em **Continuar**.
  final VoidCallback onContinuar;

  String _rotuloEfeito(EfeitoFeitico efeito) {
    return switch (efeito) {
      EfeitoFeitico.dano => 'Dano',
      EfeitoFeitico.cura => 'Cura',
      EfeitoFeitico.escudo => 'Escudo',
      EfeitoFeitico.atordoar => 'Atordoar',
      EfeitoFeitico.enfraquecer => 'Enfraquecer',
      EfeitoFeitico.queimar => 'Queimar',
      EfeitoFeitico.congelar => 'Congelar',
      EfeitoFeitico.fugir => 'Fugir',
      EfeitoFeitico.nada => 'Sem efeito',
    };
  }

  String _rotuloPotencia(Potencia potencia) {
    return switch (potencia) {
      Potencia.fraca => 'Fraca',
      Potencia.media => 'Média',
      Potencia.forte => 'Forte',
    };
  }

  Selo? _seloValor() {
    if (resultado.valor <= 0) {
      return null;
    }
    return switch (resultado.efeitoAplicado) {
      EfeitoFeitico.dano || EfeitoFeitico.congelar => Selo(
        '${resultado.valor} de dano',
        matiz: Matizes.red,
      ),
      EfeitoFeitico.cura => Selo(
        '+${resultado.valor} de vida',
        matiz: Matizes.green,
      ),
      EfeitoFeitico.escudo => Selo(
        '+${resultado.valor} de escudo',
        matiz: Matizes.sky,
      ),
      _ => null,
    };
  }

  Selo? _seloStatusMonstro() {
    final status = resultado.statusAplicado;
    if (status == null || !resultado.statusNoMonstro) {
      return null;
    }
    final unidade = status.turnosRestantes == 1 ? 'turno' : 'turnos';
    final texto = switch (status.tipo) {
      TipoStatus.atordoado => 'Atordoado ${status.turnosRestantes} $unidade',
      TipoStatus.queimando => 'Queimando ${status.turnosRestantes} $unidade',
      TipoStatus.enfraquecido =>
        'Enfraquecido ${status.turnosRestantes} $unidade',
      TipoStatus.escudo => 'Escudo ${status.valor}',
    };
    return Selo(texto, matiz: Matizes.orange);
  }

  @override
  Widget build(BuildContext context) {
    final seloValor = _seloValor();
    final seloStatus = _seloStatusMonstro();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextoContornado(
          resultado.veredito.interpretacao,
          contorno: Matizes.purple.edge,
          tamanho: 20,
          alinhamento: TextAlign.center,
        ),
        const SizedBox(height: Espaco.s3),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Espaco.s2,
          runSpacing: Espaco.s2,
          children: [
            Selo(
              resultado.fugaBloqueada
                  ? 'Fuga bloqueada'
                  : _rotuloEfeito(resultado.efeitoAplicado),
              matiz: Matizes.purple,
            ),
            Selo(
              _rotuloPotencia(resultado.veredito.potencia),
              matiz: Matizes.purple,
            ),
            ?seloValor,
            ?seloStatus,
            if (resultado.critico) const Selo('Crítico', matiz: Matizes.gold),
          ],
        ),
        const SizedBox(height: Espaco.s3),
        Painel(
          child: TextoMaquina(
            resultado.narracaoExibicao,
            estilo: const TextStyle(
              fontFamily: Fontes.texto,
              fontSize: 15,
              height: 1.35,
              color: CoresJogo.tinta,
            ),
          ),
        ),
        const SizedBox(height: Espaco.s3),
        Center(child: Estrelas(criatividade: resultado.veredito.criatividade)),
        if (resultado.ouroBonus > 0) ...[
          const SizedBox(height: Espaco.s2),
          Center(
            child: Selo(
              '+${resultado.ouroBonus} de criatividade',
              matiz: Matizes.gold,
              icone: const Icone(NomeIcone.ouro, tamanho: 16),
            ),
          ),
        ],
        const SizedBox(height: Espaco.s4),
        Chunk(
          matiz: Matizes.purple,
          semantica: 'Continuar',
          onTap: onContinuar,
          child: TextoContornado(
            'Continuar',
            contorno: Matizes.purple.edge,
            tamanho: 18,
            alinhamento: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
