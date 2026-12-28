import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:path/path.dart' as p;

/// Независимая проверка генератора QR средствами Android ML Kit, без камеры.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('ML Kit декодирует содержимое всех тестовых изображений', (
    tester,
  ) async {
    final controller = MobileScannerController(autoStart: false);
    final directory = await Directory.systemTemp.createTemp('ar_qr_test_');
    const cases = {
      'id_1': '1',
      'id_2': '2',
      'not_found_17': '17',
      'invalid_abc': 'abc',
      'invalid_negative': '-1',
      'invalid_zero': '0',
      'invalid_decimal': '1.5',
      'invalid_plus': '+1',
      'invalid_hex': '0x10',
      'overflow': '2147483648',
      'long_number': '99999999999999999999999999999999999999999999999999',
      'invalid_suffix': '2x',
      'invalid_url': 'https://example.invalid/2',
      'spaced_002': '  002  ',
    };
    try {
      for (final entry in cases.entries) {
        final asset = await rootBundle.load('test_assets/qr/${entry.key}.png');
        final file = File(p.join(directory.path, '${entry.key}.png'));
        await file.writeAsBytes(
          asset.buffer.asUint8List(asset.offsetInBytes, asset.lengthInBytes),
        );
        final capture = await controller.analyzeImage(
          file.path,
          formats: [BarcodeFormat.qrCode],
        );
        expect(
          capture?.barcodes.map((barcode) => barcode.rawValue),
          contains(entry.value),
          reason: entry.key,
        );
      }
    } finally {
      await controller.dispose();
      await directory.delete(recursive: true);
    }
  });
}
