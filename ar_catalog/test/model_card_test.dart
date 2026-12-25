import 'package:ar_catalog/data/sample_models.dart';
import 'package:ar_catalog/models/ar_model.dart';
import 'package:ar_catalog/widgets/model_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('карточка показывает данные и передаёт свой объект один раз', (
    tester,
  ) async {
    final model = sampleModels[1];
    final selections = <ArModel>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 280,
              child: ModelCard(model: model, onSelected: selections.add),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(model.title), findsOneWidget);
    expect(find.text(model.description), findsOneWidget);
    await tester.tap(find.byType(Image));
    await tester.pumpAndSettle();
    expect(selections, [model]);
  });

  testWidgets('цвет и подпись карточки меняются в промежуточном кадре', (
    tester,
  ) async {
    final selections = <ArModel>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 280,
              child: ModelCard(
                model: sampleModels.first,
                onSelected: selections.add,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final container = find.byType(AnimatedContainer);
    final backgrounds = find.descendant(
      of: container,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.position == DecorationPosition.background &&
            widget.decoration is BoxDecoration,
      ),
    );
    Color? actualColor() =>
        (tester.widget<DecoratedBox>(backgrounds.first).decoration
                as BoxDecoration)
            .color;
    double opacity() => tester
        .widget<FadeTransition>(
          find.descendant(
            of: find.byType(AnimatedOpacity),
            matching: find.byType(FadeTransition),
          ),
        )
        .opacity
        .value;

    final start = actualColor();
    expect(opacity(), 0);
    tester.widget<InkWell>(find.byType(InkWell)).onHighlightChanged!(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final intermediate = actualColor();
    expect(intermediate, isNot(start));
    expect(opacity(), inInclusiveRange(0.01, 0.99));
    await tester.pumpAndSettle();
    expect(actualColor(), isNot(intermediate));
    expect(opacity(), 1);
    tester.widget<InkWell>(find.byType(InkWell)).onHighlightChanged!(false);
    await tester.pumpAndSettle();
    expect(actualColor(), start);
    expect(opacity(), 0);
    await tester.tap(find.text('Открыть модель'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(selections, [sampleModels.first]);
  });
}
