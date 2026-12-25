import '../models/ar_model.dart';

/// Единственное соответствие между полями Dart и столбцами SQLite.
class ArModelMapper {
  static const table = 'ar_models';

  static Map<String, Object?> toRow(ArModel model) => {
    'id': model.id,
    'title': model.title,
    'description': model.description,
    'model_path': model.modelPath,
    'preview_path': model.previewPath,
    'scale': model.scale,
  };

  static T _required<T>(Map<String, Object?> row, String key) {
    final value = row[key];
    if (value is! T) {
      throw FormatException('Некорректное обязательное поле: $key');
    }
    return value;
  }

  static ArModel fromRow(Map<String, Object?> row) => ArModel(
    id: _required<int>(row, 'id'),
    title: _required<String>(row, 'title'),
    description: _required<String>(row, 'description'),
    modelPath: _required<String>(row, 'model_path'),
    previewPath: _required<String>(row, 'preview_path'),
    scale: _required<num>(row, 'scale').toDouble(),
  );
}
