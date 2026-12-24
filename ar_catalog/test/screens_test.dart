import 'dart:async';

import 'package:ar_catalog/app.dart';
import 'package:ar_catalog/data/sample_models.dart';
import 'package:ar_catalog/models/ar_model.dart';
import 'package:ar_catalog/repositories/memory_model_repository.dart';
import 'package:ar_catalog/repositories/repository_exception.dart';
import 'package:ar_catalog/screens/ar_screen.dart';
import 'package:ar_catalog/screens/home_screen.dart';
import 'package:ar_catalog/screens/scanner_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class ControlledRepository extends MemoryModelRepository {
  ControlledRepository() : super(sampleModels);

  final requests = <Completer<List<ArModel>>>[];

  @override
  Future<List<ArModel>> getAll() {
    final request = Completer<List<ArModel>>();
    requests.add(request);
    return request.future;
  }
}

void main() {
  testWidgets('приложение запускается с каталогом и тремя моделями', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArCatalogApp(repository: MemoryModelRepository(sampleModels)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('AR Catalog'), findsOneWidget);
    for (final model in sampleModels) {
      expect(find.text(model.title), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName == model.previewPath,
        ),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Сканировать QR'));
    await tester.pumpAndSettle();
    expect(find.text('Камера будет подключена в ЛР7'), findsOneWidget);
    expect(find.byType(ScannerScreen), findsNothing);
  });

  testWidgets('индикатор ожидания и однократный запрос', (tester) async {
    final repository = ControlledRepository();
    await tester.pumpWidget(ArCatalogApp(repository: repository));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 50));
    expect(repository.requests, hasLength(1));
    repository.requests.first.complete(sampleModels);
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text(sampleModels.first.title), findsOneWidget);
  });

  testWidgets('пустой каталог', (tester) async {
    await tester.pumpWidget(
      ArCatalogApp(repository: MemoryModelRepository([])),
    );
    await tester.pumpAndSettle();
    expect(find.text('Каталог пуст'), findsOneWidget);
  });

  testWidgets('ошибка репозитория и повторный запрос', (tester) async {
    final repository = ControlledRepository();
    await tester.pumpWidget(ArCatalogApp(repository: repository));
    repository.requests.first.completeError(
      const RepositoryException('Тестовая ошибка'),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Не удалось загрузить каталог'), findsOneWidget);
    expect(find.text(sampleModels.first.title), findsNothing);
    await tester.tap(find.text('Повторить'));
    await tester.pump();
    expect(repository.requests, hasLength(2));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    repository.requests.last.complete(sampleModels);
    await tester.pumpAndSettle();
    expect(find.text(sampleModels.first.title), findsOneWidget);
    expect(find.text('Повторить'), findsNothing);
  });

  testWidgets('поздний результат после закрытия экрана безопасен', (
    tester,
  ) async {
    final repository = ControlledRepository();
    await tester.pumpWidget(ArCatalogApp(repository: repository));
    await tester.pumpWidget(const SizedBox());
    repository.requests.first.complete(sampleModels);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('недоступное превью заменяется значком', (tester) async {
    final model = ArModel(
      id: 4,
      title: 'Тест',
      description: 'Описание',
      modelPath: 'assets/models/test.glb',
      previewPath: 'assets/previews/missing.png',
      scale: 1,
    );
    await tester.pumpWidget(
      ArCatalogApp(repository: MemoryModelRepository([model])),
    );
    await tester.pumpAndSettle();
    expect(find.text('Тест'), findsOneWidget);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ScannerScreen содержит назначение, но не камеру', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ScannerScreen(repository: MemoryModelRepository(sampleModels)),
      ),
    );
    expect(find.text('Сканирование QR'), findsOneWidget);
    expect(find.text('Камера будет подключена в ЛР7'), findsOneWidget);
  });

  for (final model in [sampleModels.first, sampleModels.last]) {
    testWidgets('ArScreen показывает данные модели ${model.id}', (
      tester,
    ) async {
      await tester.pumpWidget(MaterialApp(home: ArScreen(model: model)));
      expect(find.text(model.title), findsOneWidget);
      expect(find.text(model.description), findsOneWidget);
      expect(find.text('3D-просмотр будет подключён в ЛР8'), findsOneWidget);
    });
  }
}
