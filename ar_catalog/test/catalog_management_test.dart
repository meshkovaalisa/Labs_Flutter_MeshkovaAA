import 'package:ar_catalog/app.dart';
import 'package:ar_catalog/data/sample_models.dart';
import 'package:ar_catalog/models/ar_model.dart';
import 'package:ar_catalog/repositories/memory_model_repository.dart';
import 'package:ar_catalog/repositories/repository_exception.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FailingUpdateRepository extends MemoryModelRepository {
  FailingUpdateRepository() : super(sampleModels);
  bool fail = true;

  @override
  Future<bool> update(ArModel model) async {
    if (fail) throw const RepositoryException('Ошибка записи');
    return super.update(model);
  }
}

Future<void> openAction(WidgetTester tester, String text) async {
  await tester.tap(find.byTooltip('Управление каталогом'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('редактирование сохраняет модель и обновляет каталог', (
    tester,
  ) async {
    final repository = MemoryModelRepository(sampleModels);
    await tester.pumpWidget(ArCatalogApp(repository: repository));
    await tester.pumpAndSettle();
    await openAction(tester, 'Изменить: Космический шлем');
    await tester.enterText(find.byType(TextFormField), '  Новый шлем  ');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Новый шлем'), findsOneWidget);
    final result = (await repository.getById(2))!;
    expect(result.title, 'Новый шлем');
    expect(result.modelPath, sampleModels[1].modelPath);
    expect(result.description, sampleModels[1].description);
  });

  testWidgets('пустое название отклонено; ошибка записи сохраняет ввод', (
    tester,
  ) async {
    final repository = FailingUpdateRepository();
    await tester.pumpWidget(ArCatalogApp(repository: repository));
    await tester.pumpAndSettle();
    await openAction(tester, 'Изменить: Космический шлем');
    await tester.enterText(find.byType(TextFormField), '   ');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Введите название'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Новый шлем');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Ошибка записи'), findsOneWidget);
    expect(find.text('Новый шлем'), findsOneWidget);
    expect((await repository.getById(2))?.title, 'Космический шлем');
    repository.fail = false;
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect((await repository.getById(2))?.title, 'Новый шлем');
  });

  testWidgets('удаление требует подтверждения и обновляет каталог', (
    tester,
  ) async {
    final repository = MemoryModelRepository(sampleModels);
    await tester.pumpWidget(ArCatalogApp(repository: repository));
    await tester.pumpAndSettle();
    await openAction(tester, 'Удалить: Спутник');
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    expect(await repository.getById(3), isNotNull);
    await openAction(tester, 'Удалить: Спутник');
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();
    expect(await repository.getById(3), isNull);
    expect(find.text('Спутник'), findsNothing);
    expect(await repository.getAll(), hasLength(2));
  });
}
