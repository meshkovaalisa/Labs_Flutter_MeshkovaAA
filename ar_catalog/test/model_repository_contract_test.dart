import 'dart:async';

import 'package:ar_catalog/data/sample_models.dart';
import 'package:ar_catalog/models/ar_model.dart';
import 'package:ar_catalog/repositories/memory_model_repository.dart';
import 'package:ar_catalog/repositories/model_repository.dart';
import 'package:ar_catalog/repositories/repository_exception.dart';
import 'package:ar_catalog/services/qr_parser.dart';
import 'package:flutter_test/flutter_test.dart';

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
void runRepositoryContractTests(
  String name,
  RepositoryFactory create, {
  bool onDevice = false,
}) {
  void check(String description, Future<void> Function() body) {
    if (onDevice) {
      testWidgets(description, (tester) async {
        await body();
      });
    } else {
      test(description, body);
    }
  }

  group(name, () {
    late ModelRepository repository;

    setUp(() async {
      repository = await create(sampleModels.reversed.toList());
    });

    check('getAll возвращает три записи по возрастанию id', () async {
      final models = await repository.getAll();
      expect(models.map((model) => model.id), [1, 2, 3]);
    });

    check('пустой каталог возвращает пустой список', () async {
      final empty = await create([]);
      expect(await empty.getAll(), isEmpty);
    });

    check('getById возвращает нужную запись', () async {
      final model = await repository.getById(2);
      expect(model?.title, sampleModels[1].title);
    });

    check('getById для отсутствующей записи возвращает null', () async {
      expect(await repository.getById(17), isNull);
    });

    for (final invalidId in [-1, 0, 2147483648]) {
      check('getById отклоняет id $invalidId', () async {
        await expectLater(repository.getById(invalidId), throwsArgumentError);
      });

      check('delete отклоняет id $invalidId', () async {
        await expectLater(repository.delete(invalidId), throwsArgumentError);
        expect(await repository.getAll(), hasLength(3));
      });
    }

    check('верхняя граница id допустима для поиска и удаления', () async {
      expect(await repository.getById(ArModel.maxId), isNull);
      expect(await repository.delete(ArModel.maxId), isFalse);
    });

    check('insert добавляет запись в каталог', () async {
      final added = createModel(4);
      await repository.insert(added);
      expect((await repository.getById(4))?.title, added.title);
      expect((await repository.getAll()).map((m) => m.id), [1, 2, 3, 4]);
    });

    check('insert поддерживает верхнюю границу id', () async {
      await repository.insert(createModel(ArModel.maxId));
      expect((await repository.getById(ArModel.maxId))?.id, ArModel.maxId);
    });

    check('дубликат вызывает RepositoryException и не меняет запись', () async {
      final original = await repository.getById(1);
      await expectLater(
        repository.insert(createModel(1, title: 'Дубликат')),
        throwsA(isA<RepositoryException>()),
      );
      expect((await repository.getById(1))?.title, original?.title);
      expect(await repository.getAll(), hasLength(3));
    });

    check('update меняет существующую запись без изменения размера', () async {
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

    check('update не вставляет отсутствующую запись', () async {
      expect(await repository.update(createModel(17)), isFalse);
      expect(await repository.getAll(), hasLength(3));
      expect(await repository.getById(17), isNull);
    });

    check(
      'delete возвращает true, затем false, сохраняя id остальных',
      () async {
        expect(await repository.delete(3), isTrue);
        expect(await repository.delete(3), isFalse);
        expect(await repository.getById(3), isNull);
        expect((await repository.getAll()).map((m) => m.id), [1, 2]);
      },
    );

    check('результат getAll неизменяем и остаётся снимком', () async {
      final snapshot = await repository.getAll();
      expect(() => snapshot.clear(), throwsUnsupportedError);
      expect(() => snapshot[0] = createModel(17), throwsUnsupportedError);
      await repository.insert(createModel(4));
      expect(snapshot, hasLength(3));
      expect(await repository.getAll(), hasLength(4));
    });

    check(
      'полная последовательность insert → read → update → delete',
      () async {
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
      },
    );

    check('QR с ведущими нулями работает через контракт', () async {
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
