import 'dart:async';

import 'package:dart_foundations/data/sample_models.dart';
import 'package:dart_foundations/models/ar_model.dart';
import 'package:dart_foundations/repositories/memory_model_repository.dart';
import 'package:dart_foundations/repositories/model_repository.dart';
import 'package:dart_foundations/repositories/repository_exception.dart';
import 'package:dart_foundations/services/qr_parser.dart';
import 'package:test/test.dart';

typedef RepositoryFactory = FutureOr<ModelRepository> Function(
  List<ArModel> initialModels,
);

ArModel createModel(int id, {String title = 'Тестовая модель'}) => ArModel(
  id: id,
  title: title,
  description: 'Описание тестовой модели.',
  modelPath: 'assets/models/test.glb',
  previewPath: 'assets/previews/test.png',
  scale: 1.0,
);

/// Сценарии зависят от контракта, а не от конкретного способа хранения.
void runRepositoryContractTests(String name, RepositoryFactory create) {
  group(name, () {
    late ModelRepository repository;

    setUp(() async {
      repository = await create(sampleModels.reversed.toList());
    });

    test('getAll возвращает три записи по возрастанию id', () async {
      final models = await repository.getAll();
      expect(models.map((model) => model.id), [1, 2, 3]);
    });

    test('пустой каталог возвращает пустой список', () async {
      final empty = await create([]);
      expect(await empty.getAll(), isEmpty);
    });

    test('getById возвращает нужную запись', () async {
      final model = await repository.getById(2);
      expect(model?.title, sampleModels[1].title);
    });

    test('getById для отсутствующей записи возвращает null', () async {
      expect(await repository.getById(17), isNull);
    });

    for (final invalidId in [-1, 0, 2147483648]) {
      test('getById отклоняет id $invalidId', () async {
        await expectLater(repository.getById(invalidId), throwsArgumentError);
      });

      test('delete отклоняет id $invalidId', () async {
        await expectLater(repository.delete(invalidId), throwsArgumentError);
        expect(await repository.getAll(), hasLength(3));
      });
    }

    test('верхняя граница id допустима для поиска и удаления', () async {
      expect(await repository.getById(ArModel.maxId), isNull);
      expect(await repository.delete(ArModel.maxId), isFalse);
    });

    test('insert добавляет запись в каталог', () async {
      final added = createModel(4);
      await repository.insert(added);
      expect((await repository.getById(4))?.title, added.title);
      expect((await repository.getAll()).map((m) => m.id), [1, 2, 3, 4]);
    });

    test('insert поддерживает верхнюю границу id', () async {
      await repository.insert(createModel(ArModel.maxId));
      expect((await repository.getById(ArModel.maxId))?.id, ArModel.maxId);
    });

    test('дубликат вызывает RepositoryException и не меняет запись', () async {
      final original = await repository.getById(1);
      await expectLater(
        repository.insert(createModel(1, title: 'Дубликат')),
        throwsA(isA<RepositoryException>()),
      );
      expect((await repository.getById(1))?.title, original?.title);
      expect(await repository.getAll(), hasLength(3));
    });

    test('update меняет существующую запись без изменения размера', () async {
      final original = (await repository.getById(2))!;
      final updated = ArModel(
        id: original.id,
        title: 'Новое название',
        description: original.description,
        modelPath: original.modelPath,
        previewPath: original.previewPath,
        scale: original.scale,
      );
      expect(await repository.update(updated), isTrue);
      final result = (await repository.getById(2))!;
      expect(result.title, updated.title);
      expect(result.modelPath, original.modelPath);
      expect(original.title, sampleModels[1].title);
      expect(await repository.getAll(), hasLength(3));
    });

    test('update не вставляет отсутствующую запись', () async {
      expect(await repository.update(createModel(17)), isFalse);
      expect(await repository.getAll(), hasLength(3));
      expect(await repository.getById(17), isNull);
    });

    test(
      'delete возвращает true, затем false, сохраняя id остальных',
      () async {
        expect(await repository.delete(3), isTrue);
        expect(await repository.delete(3), isFalse);
        expect(await repository.getById(3), isNull);
        expect((await repository.getAll()).map((m) => m.id), [1, 2]);
      },
    );

    test('результат getAll неизменяем и остаётся снимком', () async {
      final snapshot = await repository.getAll();
      expect(() => snapshot.clear(), throwsUnsupportedError);
      expect(() => snapshot[0] = createModel(17), throwsUnsupportedError);
      await repository.insert(createModel(4));
      expect(snapshot, hasLength(3));
      expect(await repository.getAll(), hasLength(4));
    });

    test('полная последовательность insert → read → update → delete', () async {
      final model = createModel(1001);
      await repository.insert(model);
      expect((await repository.getById(1001))?.title, model.title);
      expect(
        await repository.update(createModel(1001, title: 'Изменена')),
        isTrue,
      );
      expect((await repository.getById(1001))?.title, 'Изменена');
      expect(await repository.delete(1001), isTrue);
      expect(await repository.getById(1001), isNull);
      expect(await repository.getAll(), hasLength(3));
    });

    test('QR с ведущими нулями работает через контракт', () async {
      final id = parseQrId(' 002 ');
      expect(id, 2);
      expect((await repository.getById(id!))?.title, sampleModels[1].title);
    });
  });
}

void main() {
  runRepositoryContractTests(
    'MemoryModelRepository',
    MemoryModelRepository.new,
  );

  test('изменение исходного списка не меняет репозиторий', () async {
    final source = sampleModels.reversed.toList();
    final repository = MemoryModelRepository(source);
    await repository.getAll();
    expect(source.map((m) => m.id), [3, 2, 1]);
    source.clear();
    expect(await repository.getAll(), hasLength(3));
  });

  test('дубликат в исходной коллекции вызывает RepositoryException', () {
    expect(
      () => MemoryModelRepository([sampleModels.first, sampleModels.first]),
      throwsA(isA<RepositoryException>()),
    );
  });
}
