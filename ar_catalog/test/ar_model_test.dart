import 'package:ar_catalog/models/ar_model.dart';
import 'package:flutter_test/flutter_test.dart';

ArModel createModel({
  int id = 1,
  String title = 'Робот',
  String description = 'Описание',
  String modelPath = 'assets/models/robot.glb',
  String previewPath = 'assets/previews/robot.png',
  double scale = 1.0,
}) => ArModel(
  id: id,
  title: title,
  description: description,
  modelPath: modelPath,
  previewPath: previewPath,
  scale: scale,
);

void main() {
  test('конструктор сохраняет шесть полей', () {
    final model = createModel();
    expect(model.id, 1);
    expect(model.title, 'Робот');
    expect(model.description, 'Описание');
    expect(model.modelPath, 'assets/models/robot.glb');
    expect(model.previewPath, 'assets/previews/robot.png');
    expect(model.scale, 1.0);
  });

  test('нормализация краевых пробелов', () {
    final model = createModel(title: ' Робот ', description: ' Описание ');
    expect(model.title, 'Робот');
    expect(model.description, 'Описание');
  });

  test('допустимые границы id', () {
    expect(createModel(id: 1).id, 1);
    expect(createModel(id: 2147483647).id, 2147483647);
  });

  for (final id in [-1, 0, 2147483648]) {
    test('отклоняет id $id', () {
      expect(() => createModel(id: id), throwsArgumentError);
    });
  }

  test('пустые название и описание недопустимы', () {
    expect(() => createModel(title: ' '), throwsArgumentError);
    expect(() => createModel(description: ''), throwsArgumentError);
  });

  for (final path in [
    '',
    '/assets/models/a.glb',
    'other/a.glb',
    'assets/models/a.obj',
    'assets/models/../a.glb',
    'assets/models/.glb',
    'assets/models//a.glb',
  ]) {
    test('отклоняет путь модели "$path"', () {
      expect(() => createModel(modelPath: path), throwsArgumentError);
    });
  }

  for (final path in [
    '',
    'assets/models/a.png',
    'assets/previews/a.glb',
    'assets/previews/../a.png',
  ]) {
    test('отклоняет путь превью "$path"', () {
      expect(() => createModel(previewPath: path), throwsArgumentError);
    });
  }

  for (final scale in [
    0.0,
    -1.0,
    double.nan,
    double.infinity,
    double.negativeInfinity,
  ]) {
    test('отклоняет масштаб $scale', () {
      expect(() => createModel(scale: scale), throwsArgumentError);
    });
  }

  test('положительный дробный масштаб допустим', () {
    expect(createModel(scale: 0.5).scale, 0.5);
  });
}
