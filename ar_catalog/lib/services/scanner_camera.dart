import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

typedef ScannerCameraFactory = ScannerCamera Function();

/// Граница платформенного плагина, чтобы проверять обработчик без камеры.
abstract interface class ScannerCamera {
  bool get running;
  bool get hasPermission;
  Future<void> start();
  Future<void> stop();
  Future<void> dispose();
  Widget preview(ValueChanged<List<String?>> onDetect);
}

String cameraErrorMessage(Object error) {
  if (error is MobileScannerException) {
    switch (error.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return 'Нет разрешения камеры. Разрешите камеру в настройках приложения и нажмите «Повторить».';
      case MobileScannerErrorCode.unsupported:
        return 'На устройстве нет доступной камеры.';
      case MobileScannerErrorCode.controllerAlreadyInitialized:
        return 'Камера уже занята. Закройте другое приложение камеры и повторите.';
      default:
        final details =
            '${error.errorDetails?.code} ${error.errorDetails?.message} ${error.errorDetails?.details}'
                .toLowerCase();
        if (details.contains('in use') ||
            details.contains('busy') ||
            details.contains('camera_in_use')) {
          return 'Камера занята. Закройте другое приложение камеры и повторите.';
        }
    }
  }
  return 'Не удалось запустить или остановить камеру. Попробуйте ещё раз.';
}

class MobileScannerCamera implements ScannerCamera {
  final _controller = MobileScannerController(
    autoStart: false,
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.normal,
  );

  @override
  bool get running => _controller.value.isRunning;

  @override
  bool get hasPermission => _controller.value.hasCameraPermission;

  @override
  Future<void> start() async {
    await _controller.start();
    final error = _controller.value.error;
    if (error != null) throw error;
  }

  @override
  Future<void> stop() => _controller.stop();

  @override
  Future<void> dispose() => _controller.dispose();

  @override
  Widget preview(ValueChanged<List<String?>> onDetect) => MobileScanner(
    controller: _controller,
    useAppLifecycleState: false,
    onDetect: (capture) =>
        onDetect(capture.barcodes.map((barcode) => barcode.rawValue).toList()),
    errorBuilder: (context, error) => ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(cameraErrorMessage(error), textAlign: TextAlign.center),
        ),
      ),
    ),
  );
}
