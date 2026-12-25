import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/ar_model.dart';
import 'ar_model_mapper.dart';
import 'sample_models.dart';

/// Одно соединение на приложение; отдельные имена и seed допустимы в тестах.
class DatabaseService {
  DatabaseService({this.name = 'ar_catalog.db', Iterable<ArModel>? seedModels})
    : _seed = List.unmodifiable(seedModels ?? sampleModels);

  final String name;
  final List<ArModel> _seed;
  Future<Database>? _opening;
  static const schemaVersion = 1;

  Future<Database> getDatabase() => _opening ??= _open();

  Future<Database> _open() async {
    try {
      final path = p.join(await getDatabasesPath(), name);
      return await openDatabase(
        path,
        version: schemaVersion,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE ar_models (
              id INTEGER PRIMARY KEY NOT NULL CHECK(id BETWEEN 1 AND 2147483647),
              title TEXT NOT NULL CHECK(length(trim(title)) > 0),
              description TEXT NOT NULL CHECK(length(trim(description)) > 0),
              model_path TEXT NOT NULL CHECK(model_path LIKE 'assets/models/%.glb'),
              preview_path TEXT NOT NULL CHECK(preview_path LIKE 'assets/previews/%'),
              scale REAL NOT NULL CHECK(scale > 0)
            )
          ''');
          // onCreate уже выполняется в транзакции открытия sqflite.
          for (final model in _seed) {
            await db.insert(ArModelMapper.table, ArModelMapper.toRow(model));
          }
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          // Здесь будут последовательные миграции при появлении схемы 2.
          // Не уничтожаем данные, если миграция ещё не реализована.
          throw UnsupportedError('Нет миграции $oldVersion → $newVersion');
        },
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  /// Владелец вызывает после завершения всех операций (например, в тесте).
  Future<void> close() async {
    final opening = _opening;
    if (opening == null) return;
    try {
      final db = await opening;
      await db.close();
    } finally {
      if (identical(_opening, opening)) _opening = null;
    }
  }
}
