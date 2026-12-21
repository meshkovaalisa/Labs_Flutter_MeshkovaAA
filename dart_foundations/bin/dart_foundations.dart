import 'dart:io';

import 'package:dart_foundations/data/sample_models.dart';
import 'package:dart_foundations/services/model_lookup.dart';
import 'package:dart_foundations/services/qr_parser.dart';

void main() {
  print('AR Catalog — каталог 3D-моделей');
  for (final model in sampleModels) {
    print('${model.id}. ${model.title}');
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

    final model = findModelById(sampleModels, id);
    if (model == null) {
      print('Объект не найден');
      continue;
    }

    print('Найден объект: ${model.title}');
    print('Описание: ${model.description}');
    print('Модель: ${model.modelPath}');
    print('Превью: ${model.previewPath}');
    print('Масштаб: ${model.scale}');
  }
}
