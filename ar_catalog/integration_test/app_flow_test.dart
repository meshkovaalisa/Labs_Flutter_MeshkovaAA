import 'package:ar_catalog/app.dart';
import 'package:ar_catalog/data/ar_model_mapper.dart';
import 'package:ar_catalog/data/database_service.dart';
import 'package:ar_catalog/models/ar_model.dart';
import 'package:ar_catalog/repositories/sqlite_model_repository.dart';
import 'package:ar_catalog/screens/ar_screen.dart';
import 'package:ar_catalog/screens/home_screen.dart';
import 'package:ar_catalog/screens/scanner_screen.dart';
import 'package:ar_catalog/services/scanner_camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

// Ручной ввод использует реальный QR-сервис и SQLite.
// Камера заменена: оптическое распознавание и размещение в AR проверяются отдельно.
class _ManualInputCamera implements ScannerCamera {
  @override
  bool running = false;

  @override
  bool get hasPermission => true;

  @override
  Future<void> start() async => running = true;

  @override
  Future<void> stop() async => running = false;

  @override
  Future<void> dispose() async => running = false;

  @override
  Widget preview(ValueChanged<List<String?>> onDetect) =>
      const ColoredBox(color: Colors.black);
}

// Не используем pumpAndSettle: сканер анимируется, а WebView асинхронен.
Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  final deadline = DateTime.now().add(const Duration(seconds: 15));
  do {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  } while (DateTime.now().isBefore(deadline));
  final dialogs = find.byType(AlertDialog).evaluate().length;
  final scanner = find.byType(ScannerScreen).evaluate().length;
  final home = find.byType(HomeScreen).evaluate().length;
  final fields = tester.widgetList<TextField>(find.byType(TextField));
  final input = fields.map((field) => field.controller?.text).join(', ');
  final errors = fields.map((field) => field.decoration?.errorText).join(', ');
  expect(
    finder,
    findsWidgets,
    reason:
        'Home=$home, Scanner=$scanner, dialog=$dialogs, '
        'input=$input, error=$errors, lifecycle=${tester.binding.lifecycleState}',
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await _waitFor(tester, finder);
  await tester.pump(const Duration(milliseconds: 450));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
}

Future<void> _expectModel(WidgetTester tester, ArModel expected) async {
  final screen = find.byType(ArScreen);
  await _waitFor(tester, screen);
  await tester.pump(const Duration(milliseconds: 450));
  final model = tester.widget<ArScreen>(screen).model;
  expect(model.id, expected.id);
  expect(model.title, expected.title);
  expect(model.modelPath, expected.modelPath);
  expect(find.text(expected.title), findsWidgets);
  expect(tester.takeException(), isNull);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('SQLite: каталог → карточка → QR → экран выбранной модели', (
    tester,
  ) async {
    final service = DatabaseService(
      name: 'lr09_flow_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    final repository = SqliteModelRepository(service);
    // На Android реальная IME может перезаписать синтетический ввод.
    // Тестируем Flutter-поле и QR-сервис со штатной тестовой клавиатурой.
    tester.testTextInput.register();
    addTearDown(tester.testTextInput.unregister);
    try {
      final models = await repository.getAll();
      expect(models.map((model) => model.id), [1, 2, 3]);
      final robot = models.first;
      final original = models[1];
      final helmet = ArModelMapper.fromRow({
        ...ArModelMapper.toRow(original),
        'title': 'Шлем из тестовой базы',
      });
      expect(await repository.update(helmet), isTrue);
      await service.close();

      await tester.pumpWidget(
        ArCatalogApp(
          repository: repository,
          cameraFactory: _ManualInputCamera.new,
        ),
      );
      await _tap(tester, find.text(robot.title));
      await _expectModel(tester, robot);
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await _waitFor(tester, find.byType(HomeScreen));
      expect(find.byType(ArScreen), findsNothing);

      await _tap(tester, find.text('Сканировать QR'));
      await _waitFor(tester, find.byType(ScannerScreen));
      await _tap(tester, find.text('Проверка идентификатора без камеры'));
      final field = find.byType(TextField);
      await _waitFor(tester, field);

      Future<void> search(String value) async {
        await _waitFor(
          tester,
          find.byWidgetPredicate(
            (widget) => widget is TextField && widget.enabled != false,
          ),
        );
        await tester.enterText(field, value);
        await tester.pump();
        expect(tester.widget<TextField>(field).controller?.text, value);
        final button = find.widgetWithText(FilledButton, 'Найти');
        await _waitFor(tester, button);
        expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
        await _tap(tester, button);
      }

      await search('abc');
      await _waitFor(tester, find.text('Некорректный идентификатор'));
      expect(find.byType(ArScreen), findsNothing);

      await search('17');
      await _waitFor(tester, find.text('Модель не найдена'));
      expect(find.byType(ArScreen), findsNothing);

      await search('2');
      await _expectModel(tester, helmet);
      expect(find.byType(ScannerScreen), findsNothing);
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await _waitFor(tester, find.byType(HomeScreen));
      expect(find.byType(ArScreen), findsNothing);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 450));
      await service.close();
      await deleteDatabase(p.join(await getDatabasesPath(), service.name));
    }
  });
}
