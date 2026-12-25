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
}
