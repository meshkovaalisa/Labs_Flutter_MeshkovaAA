import '../models/ar_model.dart';

/// Асинхронный контракт доступа к каталогу независимо от хранилища.
abstract interface class ModelRepository {
  /// Неизменяемый снимок каталога, отсортированный по id.
  Future<List<ArModel>> getAll();

  /// null, если запись отсутствует; ArgumentError для недопустимого id.
  Future<ArModel?> getById(int id);

  /// Добавляет запись. Дубликат id приводит к RepositoryException.
  Future<void> insert(ArModel model);

  /// Заменяет существующую запись; false, если её нет.
  Future<bool> update(ArModel model);

  /// Удаляет запись; false, если её нет.
  Future<bool> delete(int id);
}
