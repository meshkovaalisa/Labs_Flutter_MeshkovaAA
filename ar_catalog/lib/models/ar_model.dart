/// Неизменяемые данные об одной модели каталога.
class ArModel {
  static const int minId = 1;
  static const int maxId = 2147483647;

  final int id;
  final String title;
  final String description;
  final String modelPath;
  final String previewPath;
  final double scale;

  ArModel({
    required this.id,
    required String title,
    required String description,
    required String modelPath,
    required String previewPath,
    required this.scale,
  }) : title = title.trim(),
       description = description.trim(),
       modelPath = modelPath.trim(),
       previewPath = previewPath.trim() {
    if (id < minId || id > maxId) {
      throw ArgumentError.value(id, 'id', 'Недопустимый идентификатор');
    }
    if (this.title.isEmpty) {
      throw ArgumentError.value(
        title,
        'title',
        'Название не может быть пустым',
      );
    }
    if (this.description.isEmpty) {
      throw ArgumentError.value(description, 'description', 'Пустое описание');
    }
    _validateAssetPath(this.modelPath, 'modelPath', 'assets/models/', {'.glb'});
    _validateAssetPath(this.previewPath, 'previewPath', 'assets/previews/', {
      '.png',
      '.jpg',
      '.jpeg',
      '.webp',
      '.gif',
      '.bmp',
    });
    if (!scale.isFinite || scale <= 0) {
      throw ArgumentError.value(
        scale,
        'scale',
        'Масштаб должен быть конечным и положительным',
      );
    }
  }

  // Относительный путь с '/', без пустых сегментов, '.' и '..'.
  static void _validateAssetPath(
    String path,
    String argument,
    String prefix,
    Set<String> extensions,
  ) {
    final segments = path.split('/');
    final fileName = segments.last;
    final validExtension = extensions.any(
      (extension) =>
          fileName.toLowerCase().endsWith(extension) &&
          fileName.length > extension.length,
    );
    if (!path.startsWith(prefix) ||
        path.contains(RegExp(r'[\\:*?"<>|#%\x00-\x1F]')) ||
        segments.any(
          (segment) => segment.isEmpty || segment == '.' || segment == '..',
        ) ||
        !validExtension) {
      throw ArgumentError.value(path, argument, 'Недопустимый путь к ресурсу');
    }
  }
}
