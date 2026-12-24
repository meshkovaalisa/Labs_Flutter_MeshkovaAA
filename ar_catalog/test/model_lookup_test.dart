import 'package:ar_catalog/data/sample_models.dart';
import 'package:ar_catalog/models/ar_model.dart';
import 'package:ar_catalog/services/model_lookup.dart';
import 'package:ar_catalog/services/qr_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('исходный набор содержит три уникальных ID и пути', () {
    expect(sampleModels.map((model) => model.id), [1, 2, 3]);
    expect(sampleModels.map((model) => model.modelPath).toSet(), hasLength(3));
    expect(
      sampleModels.map((model) => model.previewPath).toSet(),
      hasLength(3),
    );
    expect(() => sampleModels.clear(), throwsUnsupportedError);
  });

  for (final model in sampleModels) {
    test('находит модель ${model.id}', () {
      expect(findModelById(sampleModels, model.id), same(model));
    });
  }

  test('неизвестный ID и пустой список возвращают null', () {
    expect(findModelById(sampleModels, 17), isNull);
    expect(findModelById(<ArModel>[], 1), isNull);
  });

  test('нормализованный идентификатор находит второй объект', () {
    final id = parseQrId(' 002 ');
    expect(id, 2);
    expect(findModelById(sampleModels, id!), same(sampleModels[1]));
  });
}
