import 'package:ar_catalog/widgets/scanner_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget frame({required bool active, bool motion = true, bool tickers = true}) {
  return MaterialApp(
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(disableAnimations: !motion),
        child: TickerMode(
          enabled: tickers,
          child: Center(child: ScannerFrame(active: active)),
        ),
      ),
    ),
  );
}

AlignmentGeometry line(WidgetTester tester) =>
    tester.widget<Align>(find.byKey(const ValueKey('scanner-line'))).alignment;

void main() {
  testWidgets('линия движется, останавливается и снова запускается', (
    tester,
  ) async {
    await tester.pumpWidget(frame(active: true));
    final start = line(tester);
    await tester.pump(const Duration(milliseconds: 300));
    expect(line(tester), isNot(start));
    await tester.pumpWidget(frame(active: false));
    final paused = line(tester);
    await tester.pump(const Duration(milliseconds: 700));
    expect(line(tester), paused);
    await tester.pumpWidget(frame(active: true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(line(tester), isNot(paused));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('уменьшение анимаций и TickerMode останавливают линию', (
    tester,
  ) async {
    await tester.pumpWidget(frame(active: true, motion: false));
    final reduced = line(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(line(tester), reduced);
    await tester.pumpWidget(frame(active: true, tickers: false));
    final stopped = line(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(line(tester), stopped);
    await tester.pumpWidget(frame(active: true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(line(tester), isNot(stopped));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
