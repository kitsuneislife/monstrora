import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/game/regras.dart';
import 'package:masmorra_viva/ui/kit/fita.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:material_ui/material_ui.dart';

/// Cabeçalho vermelho exibido apenas na sala do chefe indicando o modo e a fase.
class FitaChefe extends StatelessWidget {
  /// Cria a fita de chefe com a [fase] atual (1 a 3).
  const FitaChefe({super.key, this.fase = Regras.faseInicial});

  /// Fase atual do chefe (1, 2 ou 3).
  final int fase;

  @override
  Widget build(BuildContext context) {
    final faseSegura = fase.clamp(Regras.faseInicial, Regras.fase3);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Espaco.s2,
      runSpacing: Espaco.s1,
      children: [
        const Fita('Chefe', matiz: Matizes.red, tamanhoFonte: 16),
        Selo('Fase $faseSegura de ${Regras.fase3}', matiz: Matizes.red),
      ],
    );
  }
}
