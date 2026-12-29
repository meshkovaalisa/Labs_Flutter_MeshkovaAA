import 'package:ar_catalog/services/model_source_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('WebXR использует путь выбранной модели из HTTPS-каталога', () {
    const service = ModelSourceService(
      baseUrl: 'https://example.invalid/catalog/',
    );
    final uri = service.webXrUri('assets/models/helmet.glb', title: 'Шлем')!;
    expect(uri.scheme, 'https');
    expect(uri.host, 'example.invalid');
    expect(uri.path, '/catalog/web_ar/index.html');
    expect(uri.queryParameters['model'], 'assets/models/helmet.glb');
    expect(uri.queryParameters['title'], 'Шлем');
    expect(
      service
          .webXrUri('assets/models/my model.glb', title: 'Модель')!
          .queryParameters['model'],
      'assets/models/my model.glb',
    );
  });

  test('WebXR без HTTPS-источника недоступен', () {
    const service = ModelSourceService(baseUrl: '');
    expect(service.webXrUri('assets/models/robot.glb', title: 'Робот'), isNull);
  });

  test('WebXR отклоняет небезопасные пути и HTTP', () {
    const service = ModelSourceService(baseUrl: 'https://example.invalid');
    expect(
      () => service.webXrUri('assets/models/../robot.glb', title: 'Робот'),
      throwsFormatException,
    );
    const insecure = ModelSourceService(baseUrl: 'http://example.invalid');
    expect(
      () => insecure.webXrUri('assets/models/robot.glb', title: 'Робот'),
      throwsFormatException,
    );
  });

  test('незаданный HTTPS-источник оставляет локальный просмотр', () {
    expect(
      const ModelSourceService(baseUrl: '').remoteUri('assets/models/robot.glb'),
      isNull,
    );
  });
  test('путь из базы разрешается относительно каталога HTTPS', () {
    const service = ModelSourceService(
      baseUrl: 'https://example.invalid/catalog/',
    );
    expect(
      service.remoteUri('assets/models/robot.glb').toString(),
      'https://example.invalid/catalog/assets/models/robot.glb',
    );
    expect(
      service.remoteUri('assets/models/my model.glb').toString(),
      'https://example.invalid/catalog/assets/models/my%20model.glb',
    );
  });
  for (final path in [
    '../robot.glb',
    'assets/models/../robot.glb',
    '/assets/models/robot.glb',
    'assets/models/a%2frobot.glb',
    'assets/models/a.gltf',
    'assets/models/.glb',
    'https://example.invalid/a.glb',
  ]) {
    test('отклоняет некорректный путь $path', () {
      expect(
        () => const ModelSourceService().remoteUri(path),
        throwsFormatException,
      );
    });
  }
  for (final base in [
    'http://example.invalid/',
    'file:///local/',
    'https://user:pass@example.invalid/',
    'https://example.invalid/?token=secret',
  ]) {
    test('отклоняет некорректный базовый URL $base', () {
      expect(
        () =>
            ModelSourceService(baseUrl: base)
                .remoteUri('assets/models/robot.glb'),
        throwsFormatException,
      );
    });
  }
}
