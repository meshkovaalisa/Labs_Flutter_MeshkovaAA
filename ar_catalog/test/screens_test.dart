import 'dart:async';

import 'package:ar_catalog/app.dart';
import 'package:ar_catalog/data/sample_models.dart';
import 'package:ar_catalog/models/ar_model.dart';
import 'package:ar_catalog/repositories/memory_model_repository.dart';
import 'package:ar_catalog/repositories/repository_exception.dart';
import 'package:ar_catalog/screens/ar_screen.dart';
import 'package:ar_catalog/screens/home_screen.dart';
import 'package:ar_catalog/screens/scanner_screen.dart';
import 'package:ar_catalog/widgets/model_card.dart';
import 'package:ar_catalog/widgets/model_preview.dart';
import 'package:ar_catalog/widgets/scanner_frame.dart';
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

// В ScannerFrame есть повторяющаяся анимация; не ждём полного settle.
Future<void> pumpScannerRoute(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
}

class ControlledSearchRepository extends MemoryModelRepository {
  ControlledSearchRepository() : super(sampleModels);

  final lookups = <Completer<ArModel?>>[];

  @override
  Future<ArModel?> getById(int id) {
    final lookup = Completer<ArModel?>();
    lookups.add(lookup);
    return lookup.future;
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
    await pumpScannerRoute(tester);
    expect(find.text('Камера будет подключена в ЛР7'), findsOneWidget);
    expect(find.byType(ScannerScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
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
      await tester.scrollUntilVisible(
        find.text('3D-просмотр будет подключён в ЛР8'),
        150,
      );
      expect(find.text('3D-просмотр будет подключён в ЛР8'), findsOneWidget);
    });
  }

  testWidgets(
    'переходы карточек передают правильную модель и возвращают домой',
    (tester) async {
      await tester.pumpWidget(
        ArCatalogApp(repository: MemoryModelRepository(sampleModels)),
      );
      await tester.pumpAndSettle();
      for (var i = 0; i < 10; i++) {
        final model = sampleModels[i % sampleModels.length];
        final title = find.text(model.title);
        await Scrollable.ensureVisible(tester.element(title), alignment: 0.5);
        await tester.pumpAndSettle();
        await tester.tap(title);
        await tester.pumpAndSettle();
        expect(
          tester.widget<ArScreen>(find.byType(ArScreen)).model,
          same(model),
        );
        expect(find.text(model.description), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(ArScreen), findsNothing);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('двойное нажатие не добавляет второй маршрут', (tester) async {
    await tester.pumpWidget(
      ArCatalogApp(repository: MemoryModelRepository(sampleModels)),
    );
    await tester.pumpAndSettle();
    final card = find.byType(ModelCard).first;
    await tester.tap(card);
    await tester.tap(card, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(ArScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(ArScreen), findsNothing);
  });

  testWidgets(
    'ручной ввод: ошибка формата, отсутствие, затем найденная модель',
    (tester) async {
      final repository = MemoryModelRepository(sampleModels);
      await tester.pumpWidget(ArCatalogApp(repository: repository));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сканировать QR'));
      await pumpScannerRoute(tester);
      expect(
        tester.widget<ScannerScreen>(find.byType(ScannerScreen)).repository,
        same(repository),
      );
      await tester.tap(find.text('Проверка идентификатора без камеры'));
      await tester.pumpAndSettle();
      for (final entry in {
        'abc': 'Некорректный идентификатор',
        '17': 'Модель не найдена',
      }.entries) {
        await tester.enterText(find.byType(TextField), entry.key);
        await tester.tap(find.text('Найти'));
        await tester.pumpAndSettle();
        expect(find.text(entry.value), findsOneWidget);
        expect(find.byType(ArScreen), findsNothing);
      }
      await tester.enterText(find.byType(TextField), '2');
      await tester.tap(find.text('Найти'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ArScreen>(find.byType(ArScreen)).model,
        same(sampleModels[1]),
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(ScannerScreen), findsNothing);
    },
  );

  testWidgets('отмена ручного ввода не открывает модель', (tester) async {
    await tester.pumpWidget(
      ArCatalogApp(repository: MemoryModelRepository(sampleModels)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сканировать QR'));
    await pumpScannerRoute(tester);
    await tester.tap(find.text('Проверка идентификатора без камеры'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Отмена'));
    await pumpScannerRoute(tester);
    expect(find.byType(ScannerScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(ArScreen), findsNothing);
  });

  testWidgets('обновление каталога использует тот же репозиторий', (
    tester,
  ) async {
    final repository = ControlledRepository();
    await tester.pumpWidget(ArCatalogApp(repository: repository));
    repository.requests.first.complete(sampleModels);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Обновить каталог'));
    await tester.pump();
    expect(repository.requests, hasLength(2));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    repository.requests.last.complete([sampleModels.last]);
    await tester.pumpAndSettle();
    expect(find.text(sampleModels.first.title), findsNothing);
    expect(find.text(sampleModels.last.title), findsOneWidget);
  });

  for (final size in [const Size(360, 800), const Size(800, 360)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('компоновка ${size.width}x${size.height}, шрифт $scale', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          ArCatalogApp(repository: MemoryModelRepository(sampleModels)),
        );
        await tester.pumpAndSettle();
        expect(
          find.byType(size.width < 560 ? ListView : GridView),
          findsOneWidget,
        );
        expect(find.text('Сканировать QR'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.text(sampleModels.last.title),
          160,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('прокрутка сохраняется после просмотра модели', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ArCatalogApp(repository: MemoryModelRepository(sampleModels)),
    );
    await tester.pumpAndSettle();
    final title = find.text(sampleModels.last.title);
    await tester.scrollUntilVisible(title, 180);
    await Scrollable.ensureVisible(tester.element(title), alignment: 0.5);
    await tester.pumpAndSettle();
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    final offset = position.pixels;
    expect(offset, greaterThan(0));
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(find.byType(ArScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels,
      closeTo(offset, 1),
    );
  });

  testWidgets('смена loading и success действительно анимируется', (
    tester,
  ) async {
    final repository = ControlledRepository();
    await tester.pumpWidget(ArCatalogApp(repository: repository));
    expect(find.byKey(const ValueKey('loading')), findsOneWidget);
    repository.requests.single.complete(sampleModels);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('loading')), findsOneWidget);
    expect(find.byKey(const ValueKey('success')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('loading')), findsNothing);
    expect(find.byKey(const ValueKey('success')), findsOneWidget);
  });

  testWidgets('смена loading и empty действительно анимируется', (
    tester,
  ) async {
    final repository = ControlledRepository();
    await tester.pumpWidget(ArCatalogApp(repository: repository));
    repository.requests.single.complete([]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('loading')), findsOneWidget);
    expect(find.byKey(const ValueKey('empty')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Каталог пуст'), findsOneWidget);
    expect(find.byKey(const ValueKey('loading')), findsNothing);
  });

  testWidgets('Hero имеет уникальный тег и возвращается к карточке', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArCatalogApp(repository: MemoryModelRepository(sampleModels)),
    );
    await tester.pumpAndSettle();
    final tags = tester.widgetList<Hero>(find.byType(Hero)).map((h) => h.tag);
    expect(tags.toSet(), sampleModels.map((m) => modelHeroTag(m.id)).toSet());
    for (final model in sampleModels) {
      final card = find.text(model.title);
      await Scrollable.ensureVisible(tester.element(card), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(
        tester.widget<Hero>(find.byType(Hero)).tag,
        modelHeroTag(model.id),
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(ArScreen), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('повторное открытие сканера без лишних ticker', (tester) async {
    await tester.pumpWidget(
      ArCatalogApp(repository: MemoryModelRepository(sampleModels)),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.text('Сканировать QR'));
      await pumpScannerRoute(tester);
      expect(
        tester.widget<ScannerFrame>(find.byType(ScannerFrame)).active,
        isTrue,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(ScannerFrame), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('обработка ручного поиска и восстановление после ошибки', (
    tester,
  ) async {
    final repository = ControlledSearchRepository();
    await tester.pumpWidget(ArCatalogApp(repository: repository));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сканировать QR'));
    await pumpScannerRoute(tester);
    await tester.tap(find.text('Проверка идентификатора без камеры'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '17');
    await tester.tap(find.text('Найти'));
    await tester.pump();
    expect(find.text('Поиск модели…'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(
      tester.widget<ScannerFrame>(find.byType(ScannerFrame)).active,
      isFalse,
    );
    repository.lookups.single.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('Модель не найдена'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await tester.enterText(find.byType(TextField), '2');
    await tester.tap(find.text('Найти'));
    await tester.pump();
    repository.lookups.last.complete(sampleModels[1]);
    await tester.pumpAndSettle();
    expect(
      tester.widget<ArScreen>(find.byType(ArScreen)).model,
      same(sampleModels[1]),
    );
    expect(tester.takeException(), isNull);
  });
}
