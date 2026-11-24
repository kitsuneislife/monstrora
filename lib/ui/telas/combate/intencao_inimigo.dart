import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/game/combate.dart';
import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/selo_elemento.dart';

/// Exibe a próxima intenção anunciada do inimigo acima do monstro em combate.
class IntencaoInimigo extends StatelessWidget {
  /// Cria o indicador visual para [intencao].
  const IntencaoInimigo({super.key, required this.intencao});

  /// Intenção atual lida de [EstadoCombate.intencao].
  final Intencao intencao;

  /// Texto curto da [intencao] exibido no selo.
  static String textoDe(Intencao intencao) {
    return switch (intencao.tipo) {
      TipoIntencao.ataque => 'Ataque ${intencao.valorPrevisto}',
      TipoIntencao.carregar =>
        intencao.elemento == Elemento.nenhum
            ? 'Carregando golpe ${intencao.valorPrevisto}'
            : 'Carregando golpe de ${rotuloElemento(intencao.elemento).toLowerCase()} ${intencao.valorPrevisto}',
      TipoIntencao.defender => 'Defende',
      TipoIntencao.cura => 'Cura ${intencao.valorPrevisto}',
    };
  }

  NomeIcone _icone() {
    return switch (intencao.tipo) {
      TipoIntencao.ataque => NomeIcone.atacar,
      TipoIntencao.carregar => NomeIcone.feitico,
      TipoIntencao.defender => NomeIcone.defender,
      TipoIntencao.cura => NomeIcone.vida,
    };
  }

  Matiz _matiz() {
    return switch (intencao.tipo) {
      TipoIntencao.ataque => Matizes.red,
      TipoIntencao.carregar => Matizes.orange,
      TipoIntencao.defender => Matizes.sky,
      TipoIntencao.cura => Matizes.green,
    };
  }

  @override
  Widget build(BuildContext context) {
    final texto = textoDe(intencao);
    return Semantics(
      container: true,
      label: 'Intenção do inimigo: $texto',
      child: ExcludeSemantics(
        child: Selo(
          texto,
          matiz: _matiz(),
          icone: Icone(_icone(), tamanho: 14),
        ),
      ),
    );
  }
}
