import 'dart:io';

import 'package:flutter/services.dart';

enum ArAvailability {
  packagesPresent,
  missingArCore,
  missingGoogleApp,
  unsupportedPlatform,
  unknown;

  // Наличие пакетов — необходимое, но не достаточное условие работы AR.
  bool get canTryAr => this == packagesPresent;

  String get message => switch (this) {
    packagesPresent =>
      'На совместимом Android нажмите «Открыть AR» в окне модели.',
    missingArCore => 'Google Play Services for AR (ARCore) не установлен или отключён. Обычный 3D-просмотр доступен.',
    missingGoogleApp => 'Приложение Google не установлено или отключено. Обычный 3D-просмотр доступен.',
    unsupportedPlatform => 'Этот режим AR доступен только на совместимых устройствах Android. Обычный 3D-просмотр доступен на Android и iOS.',
    unknown => 'Не удалось проверить доступность AR. Обычный 3D-просмотр доступен. Откройте экран повторно для новой проверки.',
  };
}

class ArAvailabilityService {
  const ArAvailabilityService();

  static const _channel = MethodChannel('ar_catalog/ar_availability');

  Future<ArAvailability> check() async {
    if (!Platform.isAndroid) return ArAvailability.unsupportedPlatform;
    try {
      final status = await _channel.invokeMethod<String>('checkAvailability');
      return decodeStatus(status);
    } on PlatformException {
      return ArAvailability.unknown;
    } on MissingPluginException {
      return ArAvailability.unknown;
    }
  }

  static ArAvailability decodeStatus(String? status) => switch (status) {
    'packages-present' => ArAvailability.packagesPresent,
    'missing-arcore' => ArAvailability.missingArCore,
    'missing-google-app' => ArAvailability.missingGoogleApp,
    _ => ArAvailability.unknown,
  };
}
