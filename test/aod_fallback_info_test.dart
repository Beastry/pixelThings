import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_things/platform/battery_service.dart';
import 'package:pixel_things/platform/mobile/aod_fallback_info.dart';
import 'package:pixel_things/platform/mobile/keep_screen_on.dart';
import 'package:pixel_things/platform/platform_utils.dart';

void main() {
  test('charging and full use charging keep-on; other states sleep', () {
    expect(
      aodStatusForBattery(BatteryStatus.charging),
      AodStatus.chargingKeepOn,
    );
    expect(
      aodStatusForBattery(BatteryStatus.full),
      AodStatus.chargingKeepOn,
    );
    for (final status in [
      BatteryStatus.unknown,
      BatteryStatus.discharging,
      BatteryStatus.notCharging,
    ]) {
      expect(aodStatusForBattery(status), AodStatus.normalAutoSleep);
    }
  });

  test('system AOD is never reported as available', () {
    for (final platform in AodPlatformKind.values) {
      for (final status in AodStatus.values) {
        final info = AodFallbackInfo(status: status, platform: platform);
        expect(info.systemAodAvailable, isFalse);
        expect(info.systemAodHeadline, 'Not available');
        expect(
          info.systemAodExplanation,
          contains('System Always On Display is not available'),
        );
        final copy = info.visibleCopy.toLowerCase();
        expect(copy.contains('aod is on'), isFalse);
        expect(copy.contains('always on display is active'), isFalse);
        expect(copy.contains('always on display is enabled'), isFalse);
        expect(copy.contains('system aod enabled'), isFalse);
      }
    }
  });

  test('mode labels stay in plain language', () {
    expect(
      const AodFallbackInfo(
        status: AodStatus.chargingKeepOn,
        platform: AodPlatformKind.android,
      ).modeLabel,
      'Charging keep-on',
    );
    expect(
      const AodFallbackInfo(
        status: AodStatus.normalAutoSleep,
        platform: AodPlatformKind.ios,
      ).modeLabel,
      'Normal auto-sleep',
    );
    expect(
      const AodFallbackInfo(
        status: AodStatus.unsupported,
        platform: AodPlatformKind.desktop,
      ).modeLabel,
      'Unsupported',
    );
    expect(
      const AodFallbackInfo(
        status: AodStatus.manualKeepOn,
        platform: AodPlatformKind.android,
      ).modeLabel,
      'Manual keep-on',
    );
  });

  test('iOS states charging-only, foreground-only, and no lock-screen AOD', () {
    const info = AodFallbackInfo(
      status: AodStatus.chargingKeepOn,
      platform: AodPlatformKind.ios,
    );
    final text = info.visibleCopy.toLowerCase();
    expect(text, contains('charging or full'));
    expect(text, contains('foreground only'));
    expect(text, contains('lock screen'));
    expect(text, contains('no system always on display'));
    expect(info.clockLimitsLine, contains('Not on the lock screen'));
  });

  test('iOS normal auto-sleep still shows the same limits', () {
    const info = AodFallbackInfo(
      status: AodStatus.normalAutoSleep,
      platform: AodPlatformKind.ios,
    );
    expect(info.modeLabel, 'Normal auto-sleep');
    final limits = info.limitsExplanation.toLowerCase();
    expect(limits, contains('charging or full battery only'));
    expect(limits, contains('foreground only'));
    expect(limits, contains('lock screen is not kept on'));
  });

  test('Android describes the app wake lock fallback, not system AOD', () {
    const info = AodFallbackInfo(
      status: AodStatus.chargingKeepOn,
      platform: AodPlatformKind.android,
    );
    final text = info.visibleCopy.toLowerCase();
    expect(text, contains('charging or full'));
    expect(text, contains('foreground only'));
    expect(text, contains('app wake lock'));
    expect(text, contains('not system always on display'));
    expect(info.clockLimitsLine, contains('Not system AOD'));
  });

  test('desktop is unsupported and does not keep the screen on', () {
    const info = AodFallbackInfo(
      status: AodStatus.unsupported,
      platform: AodPlatformKind.desktop,
    );
    expect(info.modeLabel, 'Unsupported');
    expect(info.clockModeLine, 'Unsupported');
    expect(
      info.limitsExplanation.toLowerCase(),
      contains('does not keep the screen on'),
    );
    expect(
      info.clockLimitsLine,
      'This platform does not keep the screen on',
    );
  });

  test('non-mobile host starts unsupported and does not take a wake lock', () async {
    expect(PlatformUtils.isMobile, isFalse);
    expect(KeepScreenOn.currentStatus, AodStatus.unsupported);
    expect(KeepScreenOn.platformKind, AodPlatformKind.desktop);
    expect(KeepScreenOn.fallbackInfo.systemAodAvailable, isFalse);
    expect(KeepScreenOn.fallbackInfo.modeLabel, 'Unsupported');
    expect(await KeepScreenOn.isEnabled(), isFalse);

    await KeepScreenOn.initializeAodMode();
    expect(KeepScreenOn.isAodModeActive, isFalse);
    expect(KeepScreenOn.currentStatus, AodStatus.unsupported);
    expect(await KeepScreenOn.isEnabled(), isFalse);
  });
}
