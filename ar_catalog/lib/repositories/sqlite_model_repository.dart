import 'package:sqflite/sqflite.dart';

import '../data/ar_model_mapper.dart';
import '../data/database_service.dart';
import '../models/ar_model.dart';
import 'model_repository.dart';
import 'repository_exception.dart';

class SqliteModelRepository implements ModelRepository {
  SqliteModelRepository(this._service);

  final DatabaseService _service;
  static const _table = ArModelMapper.table;

  static void _validateId(int id) {
    if (id < ArModel.minId || id > ArModel.maxId) {
      throw ArgumentError.value(id, 'id', 'Недопустимый идентификатор');
    }
  }

  Future<T> _execute<T>(
    String message,
    Future<T> Function(Database db) operation,
  ) async {
    try {
      return await operation(await _service.getDatabase());
    } on RepositoryException {
      rethrow;
    } catch (error) {
      throw RepositoryException(message, cause: error);
    }
  }

  @override
  Future<List<ArModel>> getAll() =>
      _execute('Ошибка чтения каталога', (db) async {
        final rows = await db.query(_table, orderBy: 'id ASC');
        return List<ArModel>.unmodifiable(rows.map(ArModelMapper.fromRow));
      });

  @override
  Future<ArModel?> getById(int id) async {
    _validateId(id);
    return _execute('Ошибка поиска модели $id', (db) async {
      final rows = await db.query(
        _table,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      return rows.isEmpty ? null : ArModelMapper.fromRow(rows.single);
    });
  }

  @override
  Future<void> insert(ArModel model) =>
      _execute('Ошибка добавления модели ${model.id}', (db) async {
        try {
          await db.insert(
            _table,
            ArModelMapper.toRow(model),
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        } on DatabaseException catch (error) {
          if (error.isUniqueConstraintError()) {
            throw RepositoryException(
              'Модель с ID ${model.id} уже существует',
              cause: error,
            );
          }
          rethrow;
        }
      });

  @override
  Future<bool> update(ArModel model) =>
      _execute('Ошибка изменения модели ${model.id}', (db) async {
        final values = ArModelMapper.toRow(model)..remove('id');
        return await db.update(
              _table,
              values,
              where: 'id = ?',
              whereArgs: [model.id],
            ) ==
            1;
      });

  @override
  Future<bool> delete(int id) async {
    _validateId(id);
    return _execute('Ошибка удаления модели $id', (db) async {
      return await db.delete(_table, where: 'id = ?', whereArgs: [id]) == 1;
    });
  }
}
