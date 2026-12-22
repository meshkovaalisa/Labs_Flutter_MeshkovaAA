import 'dart:io';

import 'package:dart_foundations/data/sample_models.dart';
import 'package:dart_foundations/models/ar_model.dart';
import 'package:dart_foundations/repositories/memory_model_repository.dart';
import 'package:dart_foundations/repositories/model_repository.dart';
import 'package:dart_foundations/repositories/repository_exception.dart';
import 'package:dart_foundations/services/qr_parser.dart';

Future<void> main(List<String> arguments) async {
  final ModelRepository repository = MemoryModelRepository(sampleModels);
  if (arguments.contains('--crud-demo')) {
    try {
      await runCrudDemo(repository);
    } on RepositoryException catch (error) {
      stderr.writeln('Ошибка хранилища: ${error.message}');
    }
    return;
  }
  await runCatalog(repository);
}

Future<void> runCatalog(ModelRepository repository) async {
  print('AR Catalog — каталог 3D-моделей');
  try {
    final models = await repository.getAll();
    for (final model in models) {
      print('${model.id}. ${model.title}');
    }
  } on RepositoryException catch (error) {
    stderr.writeln('Ошибка загрузки каталога: ${error.message}');
  }
  print('Введите идентификатор модели или q для выхода.');

  while (true) {
    stdout.write('ID: ');
    final input = stdin.readLineSync();
    if (input == null || input.trim() == 'q') {
      print('Работа завершена.');
      break;
    }

    final id = parseQrId(input);
    if (id == null) {
      print('Некорректный идентификатор');
      continue;
    }

    try {
      final model = await repository.getById(id);
      if (model == null) {
        print('Объект не найден');
        continue;
      }

      print('Найден объект: ${model.title}');
      print('Описание: ${model.description}');
      print('Модель: ${model.modelPath}');
      print('Превью: ${model.previewPath}');
      print('Масштаб: ${model.scale}');
    } on RepositoryException catch (error) {
      stderr.writeln('Ошибка хранилища: ${error.message}');
    }
  }
}

/// Отдельный режим демонстрации CRUD с временным объектом.
Future<void> runCrudDemo(ModelRepository repository) async {
  final temporary = ArModel(
    id: 1001,
    title: 'Временная модель',
    description: 'Объект для демонстрации операций CRUD.',
    modelPath: 'assets/models/temporary.glb',
    previewPath: 'assets/previews/temporary.png',
    scale: 1.0,
  );
  print('Исходный каталог: ${(await repository.getAll()).length} модели');
  await repository.insert(temporary);
  print('Добавлено: ${(await repository.getById(temporary.id))?.title}');

  final updated = ArModel(
    id: temporary.id,
    title: 'Обновлённая модель',
    description: temporary.description,
    modelPath: temporary.modelPath,
    previewPath: temporary.previewPath,
    scale: temporary.scale,
  );
  final wasUpdated = await repository.update(updated);
  print(
    'Обновление: $wasUpdated, название: ${(await repository.getById(updated.id))?.title}',
  );
  final wasDeleted = await repository.delete(updated.id);
  print('Удаление: $wasDeleted');
  print('Повторное удаление: ${await repository.delete(updated.id)}');
  print('Итоговый каталог: ${(await repository.getAll()).length} модели');
}
