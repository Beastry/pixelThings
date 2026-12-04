import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_things/platform/mobile/aod_fallback_info.dart';
import 'package:pixel_things/widgets/aod_fallback_view.dart';

void main() {
  testWidgets('settings card shows unavailable AOD, the mode, and iOS limits',
      (tester) async {
    const info = AodFallbackInfo(
      status: AodStatus.chargingKeepOn,
      platform: AodPlatformKind.ios,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AodFallbackSettingsCard(info: info),
          ),
        ),
      ),
    );

    expect(find.text('SYSTEM AOD'), findsOneWidget);
    expect(find.text('Not available'), findsOneWidget);
    expect(find.text('CURRENT MODE'), findsOneWidget);
    expect(find.text('Charging keep-on'), findsOneWidget);
    expect(find.text('LIMITS'), findsOneWidget);
    expect(find.textContaining('foreground only'), findsOneWidget);
    expect(find.textContaining('lock screen is not kept on'), findsOneWidget);
    expect(find.textContaining('System AOD is on'), findsNothing);
    expect(find.textContaining('Always On Display is active'), findsNothing);
  });

  testWidgets('clock strip names the mode without claiming system AOD',
      (tester) async {
    const info = AodFallbackInfo(
      status: AodStatus.normalAutoSleep,
      platform: AodPlatformKind.android,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: AodFallbackClockBar(info: info),
          ),
        ),
      ),
    );

    expect(find.text('SYSTEM AOD: NOT AVAILABLE'), findsOneWidget);
    expect(find.text('Normal auto-sleep'), findsOneWidget);
    expect(
      find.text('Charging or full only. Foreground only. Not system AOD'),
      findsOneWidget,
    );
    final height = tester.getSize(find.byType(AodFallbackClockBar)).height;
    expect(height, greaterThan(0));
    expect(height, lessThan(96));
  });

  testWidgets('clock strip sits below the canvas instead of over it',
      (tester) async {
    const info = AodFallbackInfo(
      status: AodStatus.unsupported,
      platform: AodPlatformKind.desktop,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              Expanded(
                child: ColoredBox(
                  key: Key('clock-canvas'),
                  color: Color(0xFF000000),
                ),
              ),
              AodFallbackClockBar(info: info),
            ],
          ),
        ),
      ),
    );

    final canvas = tester.getRect(find.byKey(const Key('clock-canvas')));
    final bar = tester.getRect(find.byType(AodFallbackClockBar));
    expect(bar.top, greaterThanOrEqualTo(canvas.bottom - 0.1));
    expect(bar.height, lessThan(96));
    expect(find.text('Unsupported'), findsOneWidget);
    expect(
      find.text('This platform does not keep the screen on'),
      findsOneWidget,
    );
  });

  testWidgets('live view on this host shows the desktop unsupported fallback',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                AodFallbackView(compact: true),
                AodFallbackView(),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('SYSTEM AOD: NOT AVAILABLE'), findsOneWidget);
    expect(find.text('Not available'), findsOneWidget);
    expect(find.text('Unsupported'), findsNWidgets(2));
    expect(find.textContaining('does not keep the screen on'), findsWidgets);
  });
}
