import 'dart:typed_data';

import 'package:ar_catalog/data/sample_models.dart';
import 'package:ar_catalog/screens/ar_screen.dart';
import 'package:ar_catalog/services/ar_availability_service.dart';
import 'package:ar_catalog/services/model_source_service.dart';
import 'package:ar_catalog/widgets/interactive_model_viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('ответ Android разрешает AR только при наличии обоих пакетов', () {
    expect(
      ArAvailabilityService.decodeStatus('packages-present').canTryAr,
      isTrue,
    );
    expect(
      ArAvailabilityService.decodeStatus('missing-arcore'),
      ArAvailability.missingArCore,
    );
    expect(
      ArAvailabilityService.decodeStatus('missing-google-app'),
      ArAvailability.missingGoogleApp,
    );
    expect(ArAvailabilityService.decodeStatus(null), ArAvailability.unknown);
    expect(ArAvailabilityService.decodeStatus('unexpected').canTryAr, isFalse);
  });

  test('без сервисов ModelViewer не содержит кнопку AR, но сохраняет 3D', () {
    for (final enabled in [false, true]) {
      final viewer = buildInteractiveViewer(
        ModelViewRequest(
          model: sampleModels.first,
          source: sampleModels.first.modelPath,
          channel: 'TestEvents',
          arEnabled: enabled,
        ),
        (_) {},
      ) as ModelViewer;
      expect(viewer.ar, enabled);
      expect(viewer.cameraControls, isTrue);
      expect(viewer.src, sampleModels.first.modelPath);
      expect(
        viewer.innerModelViewerHtml,
        enabled ? contains('Открыть AR') : isNull,
      );
    }
  });

  for (final status in [
    ArAvailability.missingArCore,
    ArAvailability.missingGoogleApp,
    ArAvailability.unknown,
  ]) {
    testWidgets('недоступная AR ($status) не блокирует 3D', (tester) async {
      ModelViewRequest? request;
      ValueChanged<String>? event;
      await tester.pumpWidget(
        MaterialApp(
          home: ArScreen(
            model: sampleModels.first,
            assetLoader: (_) async => ByteData(12),
            arAvailabilityCheck: () async => status,
            viewerBuilder: (value, callback) {
              request = value;
              event = callback;
              return const SizedBox.expand();
            },
          ),
        ),
      );
      await tester.pump();
      expect(request!.source, sampleModels.first.modelPath);
      expect(request!.arEnabled, isFalse);
      event!('ready');
      event!('ar-available');
      await tester.pump();
      final button = find.widgetWithText(OutlinedButton, 'Подготовить AR');
      await tester.scrollUntilVisible(button, 100);
      expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
      expect(find.text(status.message), findsOneWidget);
    });
  }
  for (final model in sampleModels) {
    test('GLB ${model.id} имеет корректный заголовок и ресурс', () async {
      final data = await rootBundle.load(model.modelPath);
      expect(data.getUint32(0, Endian.little), 0x46546c67);
      expect(data.getUint32(4, Endian.little), 2);
      expect(data.getUint32(8, Endian.little), data.lengthInBytes);
      expect(data.lengthInBytes, lessThan(10 * 1024 * 1024));
    });
  }

  testWidgets('путь модели, scale, ready/error и устаревшее событие', (
    tester,
  ) async {
    final callbacks = <String, ValueChanged<String>>{};
    ModelViewRequest? request;
    await tester.pumpWidget(
      MaterialApp(
        home: ArScreen(
          model: sampleModels[1],
          assetLoader: (_) async => ByteData(12),
          viewerBuilder: (value, event) {
            request = value;
            callbacks[value.channel] = event;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    await tester.pump();
    expect(request!.source, sampleModels[1].modelPath);
    expect(request!.scale, '1.0 1.0 1.0');
    final old = request!.channel;
    callbacks[old]!('ready');
    await tester.pump();
    expect(find.text('Загрузка 3D-модели…'), findsNothing);
    callbacks[old]!('error');
    await tester.pump();
    expect(find.textContaining('Не удалось прочитать GLB'), findsOneWidget);
    await tester.ensureVisible(find.text('Повторить'));
    await tester.tap(find.text('Повторить'));
    await tester.pump();
    expect(request!.channel, isNot(old));
    callbacks[old]!('ready');
    await tester.pump();
    expect(find.text('Загрузка 3D-модели…'), findsOneWidget);
    callbacks[request!.channel]!('ready');
    await tester.pump();
    expect(find.text('Загрузка 3D-модели…'), findsNothing);
  });

  testWidgets('отсутствующий asset даёт ошибку и не создаёт WebView', (
    tester,
  ) async {
    var built = false;
    await tester.pumpWidget(
      MaterialApp(
        home: ArScreen(
          model: sampleModels[0],
          assetLoader: (_) async => throw StateError('missing'),
          viewerBuilder: (_, _) {
            built = true;
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pump();
    expect(built, isFalse);
    expect(find.textContaining('Файл модели не найден'), findsOneWidget);
  });

  testWidgets(
    'HTTPS выбирается по пути модели и возвращается к локальному GLB',
    (tester) async {
      ModelViewRequest? request;
      ValueChanged<String>? event;
      await tester.pumpWidget(
        MaterialApp(
          home: ArScreen(
            model: sampleModels[2],
            sourceService: const ModelSourceService(
              baseUrl: 'https://example.invalid/',
            ),
            assetLoader: (_) async => ByteData(12),
            arAvailabilityCheck: () async => ArAvailability.packagesPresent,
            viewerBuilder: (value, callback) {
              request = value;
              event = callback;
              return const SizedBox.expand();
            },
          ),
        ),
      );
      await tester.pump();
      expect(request!.arEnabled, isTrue);
      event!('ready');
      await tester.pump();
      await tester.scrollUntilVisible(find.text('Подготовить AR'), 200);
      await tester.ensureVisible(find.text('Подготовить AR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Подготовить AR'));
      await tester.pump();
      expect(
        request!.source,
        'https://example.invalid/assets/models/satellite.glb',
      );
      event!('error');
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Вернуться к локальному 3D'),
        100,
      );
      await tester.ensureVisible(find.text('Вернуться к локальному 3D'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Вернуться к локальному 3D'));
      await tester.pump();
      expect(request!.source, sampleModels[2].modelPath);
      event!('ready');
      await tester.pump();
    },
  );

  testWidgets('тайм-аут не оставляет бесконечное ожидание', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ArScreen(
          model: sampleModels[0],
          assetLoader: (_) async => ByteData(12),
          viewerBuilder: (_, _) => const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 31));
    expect(
      find.textContaining('Просмотрщик не ответил вовремя'),
      findsOneWidget,
    );
  });
}
