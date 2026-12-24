import '../models/ar_model.dart';
import 'model_repository.dart';
import 'repository_exception.dart';

/// Хранилище в памяти. После завершения программы изменения исчезают.
class MemoryModelRepository implements ModelRepository {
  final Map<int, ArModel> _models = {};

  MemoryModelRepository(Iterable<ArModel> initialModels) {
    for (final model in initialModels) {
      _insertUnique(model);
    }
  }

  static void _validateId(int id) {
    if (id < ArModel.minId || id > ArModel.maxId) {
      throw ArgumentError.value(id, 'id', 'Недопустимый идентификатор');
    }
  }

  void _insertUnique(ArModel model) {
    if (_models.containsKey(model.id)) {
      throw RepositoryException('Модель с ID ${model.id} уже существует');
    }
    _models[model.id] = model;
  }

  @override
  Future<List<ArModel>> getAll() async {
    final sorted = _models.values.toList();
    sorted.sort((a, b) => a.id.compareTo(b.id));
    return List.unmodifiable(sorted);
  }

  @override
  Future<ArModel?> getById(int id) async {
    _validateId(id);
    return _models[id];
  }

  @override
  Future<void> insert(ArModel model) async {
    _insertUnique(model);
  }

  @override
  Future<bool> update(ArModel model) async {
    if (!_models.containsKey(model.id)) return false;
    _models[model.id] = model;
    return true;
  }

  @override
  Future<bool> delete(int id) async {
    _validateId(id);
    return _models.remove(id) != null;
  }
}
