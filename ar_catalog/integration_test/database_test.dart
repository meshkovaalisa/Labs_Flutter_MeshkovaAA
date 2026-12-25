import 'package:ar_catalog/app.dart';
import 'package:ar_catalog/data/ar_model_mapper.dart';
import 'package:ar_catalog/data/database_service.dart';
import 'package:ar_catalog/data/sample_models.dart';
import 'package:ar_catalog/models/ar_model.dart';
import 'package:ar_catalog/repositories/repository_exception.dart';
import 'package:ar_catalog/repositories/sqlite_model_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../test/model_repository_contract_test.dart' as contract;

class FailingService extends DatabaseService {
  @override
  Future<Database> getDatabase() async => throw StateError('Ошибка открытия');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final services = <DatabaseService>[];
  final names = <String>{};
  var counter = 0;

  DatabaseService create({List<ArModel>? seed}) {
    final name =
        'lr06_test_${DateTime.now().microsecondsSinceEpoch}_${counter++}.db';
    names.add(name);
    final service = DatabaseService(name: name, seedModels: seed);
    services.add(service);
    return service;
  }

  DatabaseService reopen(DatabaseService old) {
    final service = DatabaseService(name: old.name);
    services.add(service);
    return service;
  }

  tearDown(() async {
    for (final service in services.reversed) {
      await service.close();
    }
    for (final name in names) {
      await deleteDatabase(p.join(await getDatabasesPath(), name));
    }
    services.clear();
    names.clear();
  });

  contract.runRepositoryContractTests('SQLite на Android', (seed) async {
    return SqliteModelRepository(create(seed: seed));
  }, onDevice: true);

  testWidgets('два первых запроса используют одно открытие и три seed-записи', (
    tester,
  ) async {
    final service = create();
    final first = service.getDatabase();
    final second = service.getDatabase();
    expect(identical(first, second), isTrue);
    final connections = await Future.wait([first, second]);
    expect(identical(connections.first, connections.last), isTrue);
    expect((await SqliteModelRepository(service).getAll()).map((m) => m.id), [
      1,
      2,
      3,
    ]);
  });

  testWidgets(
    'изменение и вставка сохраняются после закрытия и нового открытия',
    (tester) async {
      final service = create();
      final repository = SqliteModelRepository(service);
      final original = (await repository.getById(2))!;
      final changed = ArModelMapper.fromRow({
        ...ArModelMapper.toRow(original),
        'title': 'Сохранённый шлем',
      });
      expect(await repository.update(changed), isTrue);
      await repository.insert(contract.createModel(1001));
      await service.close();
      final fresh = SqliteModelRepository(reopen(service));
      expect((await fresh.getById(2))?.title, changed.title);
      expect((await fresh.getById(1001))?.id, 1001);
      expect(await fresh.delete(1001), isTrue);
      expect(await fresh.getAll(), hasLength(3));
    },
  );

  testWidgets('после удаления всех записей seed не восстанавливается', (
    tester,
  ) async {
    final service = create();
    final repository = SqliteModelRepository(service);
    for (final model in await repository.getAll()) {
      expect(await repository.delete(model.id), isTrue);
    }
    await service.close();
    expect(await SqliteModelRepository(reopen(service)).getAll(), isEmpty);
  });

  testWidgets('повреждённая строка даёт RepositoryException', (tester) async {
    final service = create();
    final db = await service.getDatabase();
    await db.update(
      ArModelMapper.table,
      {'preview_path': 'assets/previews/bad.txt'},
      where: 'id = ?',
      whereArgs: [2],
    );
    final repository = SqliteModelRepository(service);
    await expectLater(repository.getAll(), throwsA(isA<RepositoryException>()));
    await expectLater(
      repository.getById(2),
      throwsA(isA<RepositoryException>()),
    );
  });

  testWidgets('исключение во второй операции откатывает транзакцию', (
    tester,
  ) async {
    final service = create();
    final db = await service.getDatabase();
    await expectLater(
      db.transaction((txn) async {
        await txn.insert(
          ArModelMapper.table,
          ArModelMapper.toRow(contract.createModel(1001)),
        );
        await txn.insert(
          ArModelMapper.table,
          ArModelMapper.toRow(sampleModels.first),
        );
      }),
      throwsA(isA<DatabaseException>()),
    );
    final repository = SqliteModelRepository(service);
    expect(await repository.getById(1001), isNull);
    expect(await repository.getAll(), hasLength(3));
  });

  testWidgets('ошибка открытия отличима от пустого каталога', (tester) async {
    final repository = SqliteModelRepository(FailingService());
    await expectLater(repository.getAll(), throwsA(isA<RepositoryException>()));
    await tester.pumpWidget(ArCatalogApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.textContaining('Не удалось загрузить каталог'), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);
  });

  testWidgets(
    'сбой заполнения сбрасывает Future открытия и не оставляет частичный seed',
    (tester) async {
      final service = create(seed: [sampleModels.first, sampleModels.first]);
      final first = service.getDatabase();
      await expectLater(first, throwsA(isA<DatabaseException>()));
      final retry = service.getDatabase();
      expect(identical(first, retry), isFalse);
      await expectLater(retry, throwsA(isA<DatabaseException>()));
      final valid = SqliteModelRepository(reopen(service));
      expect((await valid.getAll()).map((m) => m.id), [1, 2, 3]);
    },
  );

  testWidgets(
    'Home читает название из SQLite после сохранения и повторного открытия',
    (tester) async {
      final service = create();
      final repository = SqliteModelRepository(service);
      final row = ArModelMapper.toRow((await repository.getById(2))!);
      expect(
        await repository.update(
          ArModelMapper.fromRow({...row, 'title': 'Шлем из базы'}),
        ),
        isTrue,
      );
      await service.close();
      final fresh = SqliteModelRepository(reopen(service));
      await tester.pumpWidget(ArCatalogApp(repository: fresh));
      await tester.pumpAndSettle();
      expect(find.text('Шлем из базы'), findsOneWidget);
      expect(find.text(sampleModels[1].title), findsNothing);
      await tester.tap(find.text('Шлем из базы'));
      await tester.pumpAndSettle();
      expect(find.text('Шлем из базы'), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
