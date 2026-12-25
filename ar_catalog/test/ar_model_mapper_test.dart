import 'package:ar_catalog/data/ar_model_mapper.dart';
import 'package:ar_catalog/data/sample_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final model = sampleModels.first;
  final row = ArModelMapper.toRow(model);

  test('round-trip сохраняет все шесть полей', () {
    expect(
      row.keys,
      unorderedEquals([
        'id',
        'title',
        'description',
        'model_path',
        'preview_path',
        'scale',
      ]),
    );
    expect(ArModelMapper.toRow(ArModelMapper.fromRow(row)), row);
  });
  test('целочисленный scale преобразуется в double', () {
    expect(ArModelMapper.fromRow({...row, 'scale': 2}).scale, 2.0);
  });
  test('отсутствующий model_path отклоняется', () {
    final invalid = Map<String, Object?>.of(row)..remove('model_path');
    expect(() => ArModelMapper.fromRow(invalid), throwsFormatException);
  });
  test('неверный тип title отклоняется', () {
    expect(
      () => ArModelMapper.fromRow({...row, 'title': 123}),
      throwsFormatException,
    );
  });
  for (final scale in [0, -1, double.infinity, double.nan]) {
    test('недопустимый scale $scale отклоняется', () {
      expect(
        () => ArModelMapper.fromRow({...row, 'scale': scale}),
        throwsArgumentError,
      );
    });
  }
  test('неверный путь к превью отклоняется конструктором', () {
    expect(
      () => ArModelMapper.fromRow({
        ...row,
        'preview_path': 'assets/previews/not-image.txt',
      }),
      throwsArgumentError,
    );
  });
}
