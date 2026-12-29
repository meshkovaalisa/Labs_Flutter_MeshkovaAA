/// Строит HTTPS-адрес из того же относительного пути, который хранится в SQLite.
class ModelSourceService {
  const ModelSourceService({
    this.baseUrl = const String.fromEnvironment(
      'AR_MODEL_BASE_URL',
      defaultValue: 'https://meshkovaalisa.github.io/Labs_Flutter_MeshkovaAA/',
    ),
  });

  final String baseUrl;

  /// WebXR открывает тот же GLB из того же HTTPS-каталога.
  Uri? webXrUri(String modelPath, {required String title}) {
    final remote = remoteUri(modelPath);
    if (remote == null) return null;
    final count = remote.pathSegments.length - modelPath.split('/').length;
    return remote.replace(
      pathSegments: [
        ...remote.pathSegments.take(count),
        'web_ar',
        'index.html',
      ],
      queryParameters: {'model': modelPath, 'title': title},
    );
  }

  Uri? remoteUri(String modelPath) {
    final segments = modelPath.split('/');
    if (segments.length < 3 ||
        segments[0] != 'assets' ||
        segments[1] != 'models' ||
        segments.any((part) => part.isEmpty || part == '.' || part == '..') ||
        modelPath.contains(RegExp(r'[\\:*?"<>|#%\x00-\x1f]')) ||
        !segments.last.toLowerCase().endsWith('.glb') ||
        segments.last.length <= 4) {
      throw const FormatException('Некорректный путь модели');
    }
    if (baseUrl.trim().isEmpty) return null;
    final base = Uri.tryParse(baseUrl);
    if (base == null ||
        base.scheme != 'https' ||
        base.host.isEmpty ||
        base.hasQuery ||
        base.hasFragment ||
        base.userInfo.isNotEmpty) {
      throw const FormatException(
        'Для AR требуется публичный базовый HTTPS-адрес',
      );
    }
    return base.replace(
      pathSegments: [
        ...base.pathSegments.where((part) => part.isNotEmpty),
        ...segments,
      ],
    );
  }
}
