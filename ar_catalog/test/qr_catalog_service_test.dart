import 'package:ar_catalog/data/sample_models.dart';
import 'package:ar_catalog/models/ar_model.dart';
import 'package:ar_catalog/repositories/memory_model_repository.dart';
import 'package:ar_catalog/repositories/repository_exception.dart';
import 'package:ar_catalog/services/qr_catalog_service.dart';
import 'package:flutter_test/flutter_test.dart';

class RecordingRepository extends MemoryModelRepository {
  RecordingRepository() : super(sampleModels);
  final ids = <int>[];
  bool fail = false;

  @override
  Future<ArModel?> getById(int id) async {
    ids.add(id);
    if (fail) throw const RepositoryException('База недоступна');
    return super.getById(id);
  }
}

void main() {
  for (final input in <String?>[
    null,
    '',
    'abc',
    '-1',
    '0',
    '1.5',
    '+1',
    '0x10',
    '2147483648',
    '9999999999999999999999999999999999',
    '2x',
    'https://example.invalid/2',
  ]) {
    test('invalid: $input не вызывает репозиторий', () async {
      final repo = RecordingRepository();
      final result = await QrCatalogService(repo).resolve(input);
      expect(result.kind, QrResultKind.invalid);
      expect(repo.ids, isEmpty);
    });
  }
  test('002 с пробелами ищет именно ID 2', () async {
    final repo = RecordingRepository();
    final result = await QrCatalogService(repo).resolve(' 002 ');
    expect(repo.ids, [2]);
    expect(result.kind, QrResultKind.found);
    expect(result.model, same(sampleModels[1]));
  });
  test('17 отсутствует, ошибка хранилища имеет другой исход', () async {
    final repo = RecordingRepository();
    final service = QrCatalogService(repo);
    expect((await service.resolve('17')).kind, QrResultKind.notFound);
    repo.fail = true;
    expect((await service.resolve('2')).kind, QrResultKind.storageError);
    expect(repo.ids, [17, 2]);
  });
}
