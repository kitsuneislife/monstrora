import 'dart:ui' show Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/app/tempos.dart';
import 'package:masmorra_viva/ui/kit/brilho.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';

Widget _envelopar(Widget child) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: child),
  );
}

void main() {
  tearDown(() {
    Chunk.onPressFeedback = null;
  });

  testWidgets('tap chama onTap e dispara onPressFeedback', (tester) async {
    var toques = 0;
    var feedbacks = 0;
    Chunk.onPressFeedback = () => feedbacks++;

    await tester.pumpWidget(
      _envelopar(
        Chunk(
          matiz: Matizes.sky,
          onTap: () => toques++,
          child: const Text('Atacar'),
        ),
      ),
    );

    await tester.tap(find.byType(Chunk));
    await tester.pumpAndSettle();

    expect(toques, 1);
    expect(feedbacks, 1);
  });

  testWidgets(
    'desabilitado não chama onTap nem onPressFeedback e usa matiz desabilitado',
    (tester) async {
      var toques = 0;
      var feedbacks = 0;
      Chunk.onPressFeedback = () => feedbacks++;

      await tester.pumpWidget(
        _envelopar(
          Chunk(
            matiz: Matizes.sky,
            habilitado: false,
            onTap: () => toques++,
            child: const Text('Atacar'),
          ),
        ),
      );

      await tester.tap(find.byType(Chunk));
      await tester.pumpAndSettle();

      expect(toques, 0);
      expect(feedbacks, 0);

      final container = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      final decoracao = container.decoration! as BoxDecoration;
      final gradiente = decoracao.gradient! as LinearGradient;

      expect(gradiente.colors, [
        Matizes.desabilitado.top,
        Matizes.desabilitado.base,
        Matizes.desabilitado.bottom,
      ]);
      expect(decoracao.boxShadow!.single.color, Matizes.desabilitado.edge);
    },
  );

  testWidgets('respeita alvo de toque mínimo de 48x48 dp', (tester) async {
    await tester.pumpWidget(
      _envelopar(
        Chunk(
          matiz: Matizes.green,
          padding: EdgeInsets.zero,
          onTap: () {},
          child: const SizedBox(width: 8, height: 8),
        ),
      ),
    );

    final tamanho = tester.getSize(find.byType(Chunk));
    expect(tamanho.width, greaterThanOrEqualTo(Espaco.toqueMin));
    expect(tamanho.height, greaterThanOrEqualTo(Espaco.toqueMin));
    expect(Espaco.toqueMin, 48.0);
  });

  testWidgets('expõe Semantics de botão, estado e rótulo', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _envelopar(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Chunk(
                key: const Key('ativo'),
                matiz: Matizes.purple,
                semantica: 'Lançar feitiço livre',
                onTap: () {},
                child: const Text('Feitiço'),
              ),
              Chunk(
                key: const Key('inativo'),
                matiz: Matizes.red,
                habilitado: false,
                semantica: 'Poção indisponível',
                onTap: () {},
                child: const Text('Poção'),
              ),
              Chunk(
                key: const Key('sem_rotulo'),
                matiz: Matizes.sky,
                onTap: () {},
                child: const Text('Equipar'),
              ),
            ],
          ),
        ),
      );

      final ativo = tester.getSemantics(find.byKey(const Key('ativo')));
      expect(ativo.label, 'Lançar feitiço livre');
      expect(ativo.flagsCollection.isButton, isTrue);
      expect(ativo.flagsCollection.isEnabled, Tristate.isTrue);
      expect(ativo.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);

      final inativo = tester.getSemantics(find.byKey(const Key('inativo')));
      expect(inativo.label, 'Poção indisponível');
      expect(inativo.flagsCollection.isButton, isTrue);
      expect(inativo.flagsCollection.isEnabled, Tristate.isFalse);
      expect(
        inativo.getSemanticsData().hasAction(SemanticsAction.tap),
        isFalse,
      );

      final semRotulo = tester.getSemantics(
        find.byKey(const Key('sem_rotulo')),
      );
      expect(semRotulo.label, 'Equipar');
      expect(semRotulo.flagsCollection.isButton, isTrue);
      expect(semRotulo.flagsCollection.isEnabled, Tristate.isTrue);
    } finally {
      handle.dispose();
    }
  });

  testWidgets(
    'pressionar afunda o conteúdo em lip e zera a sombra em Tempos.toque',
    (tester) async {
      await tester.pumpWidget(
        _envelopar(
          Chunk(
            matiz: Matizes.gold,
            lip: Lip.lg,
            onTap: () {},
            child: const Text('Descer'),
          ),
        ),
      );

      BoxDecoration lerDecoracao() {
        final container = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        return container.decoration! as BoxDecoration;
      }

      Matrix4? lerTransform() {
        final container = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        return container.transform;
      }

      expect(lerTransform()!.getTranslation().y, 0.0);
      expect(lerDecoracao().boxShadow!.single.offset, const Offset(0, Lip.lg));

      final gesto = await tester.press(find.byType(Chunk));
      await tester.pump();
      await tester.pump(Tempos.toque);

      expect(lerTransform()!.getTranslation().y, Lip.lg);
      expect(lerDecoracao().boxShadow!.single.offset, Offset.zero);

      await gesto.up();
      await tester.pumpAndSettle();

      expect(lerTransform()!.getTranslation().y, 0.0);
      expect(lerDecoracao().boxShadow!.single.offset, const Offset(0, Lip.lg));
    },
  );

  testWidgets('renderiza faixas de brilho e sombra dentro de ClipRRect', (
    tester,
  ) async {
    await tester.pumpWidget(
      _envelopar(
        Chunk(matiz: Matizes.sky, onTap: () {}, child: const Text('Equipar')),
      ),
    );

    final clipFinder = find.descendant(
      of: find.byType(Chunk),
      matching: find.byType(ClipRRect),
    );
    expect(clipFinder, findsOneWidget);

    expect(
      find.descendant(of: clipFinder, matching: find.byType(BrilhoTopo)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: clipFinder, matching: find.byType(SombraBase)),
      findsOneWidget,
    );
  });

  testWidgets(
    'arrastar além do slop cancela o pressionamento e não dispara onTap',
    (tester) async {
      var toques = 0;

      await tester.pumpWidget(
        _envelopar(
          Chunk(
            matiz: Matizes.orange,
            onTap: () => toques++,
            child: const Text('Baú'),
          ),
        ),
      );

      final centro = tester.getCenter(find.byType(Chunk));
      final gesto = await tester.startGesture(centro);
      await tester.pump(Tempos.toque);

      var container = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      expect(container.transform!.getTranslation().y, Lip.md);

      await gesto.moveBy(const Offset(0, 40));
      await tester.pumpAndSettle();

      container = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      expect(container.transform!.getTranslation().y, 0.0);

      await gesto.up();
      await tester.pumpAndSettle();
      expect(toques, 0);
    },
  );
}
