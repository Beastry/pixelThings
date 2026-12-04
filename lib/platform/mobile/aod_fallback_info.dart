import 'package:pixel_things/platform/battery_service.dart';

/// What the app is doing about the screen staying on.
///
/// This is the charging keep-on fallback from issue #1. It is not system
/// Always On Display. [AodStatus.chargingKeepOn] means an app wake lock is
/// held while the device is charging or full. [AodStatus.normalAutoSleep]
/// means that wake lock is off. [AodStatus.unsupported] means this platform
/// does not keep the screen on at all.
enum AodStatus {
  /// Screen is kept on because the device is charging or full.
  chargingKeepOn,

  /// Screen is kept on because the app asked, ignoring the charger.
  manualKeepOn,

  /// Wake lock is off. The system may sleep on its own.
  normalAutoSleep,

  /// This platform does not keep the screen on.
  unsupported,
}

/// Phone, desktop, or anything else the copy needs to describe.
enum AodPlatformKind {
  android,
  ios,
  desktop,
  other,
}

/// Maps a battery reading to the charging keep-on fallback.
///
/// Charging and full keep the screen on. Every other reading restores
/// normal auto-sleep. This does not talk to a system AOD API.
AodStatus aodStatusForBattery(BatteryStatus status) {
  final chargingOrFull =
      status == BatteryStatus.charging || status == BatteryStatus.full;
  return chargingOrFull
      ? AodStatus.chargingKeepOn
      : AodStatus.normalAutoSleep;
}

/// Plain-language description of the keep-on fallback.
///
/// [systemAodAvailable] is always false. Third-party Android apps have no
/// public system AOD API, and iOS has no system AOD API. Callers must show
/// that instead of treating a missing API as a silent success.
class AodFallbackInfo {
  final AodStatus status;
  final AodPlatformKind platform;

  const AodFallbackInfo({
    required this.status,
    required this.platform,
  });

  /// This app never turns on system Always On Display.
  bool get systemAodAvailable => false;

  /// Short status for the settings card.
  String get systemAodHeadline => 'Not available';

  String get systemAodExplanation =>
      'System Always On Display is not available in this app. '
      'Android does not offer third-party apps a public system AOD API, '
      'and iOS has no system AOD API.';

  String get modeLabel {
    switch (status) {
      case AodStatus.chargingKeepOn:
        return 'Charging keep-on';
      case AodStatus.manualKeepOn:
        return 'Manual keep-on';
      case AodStatus.normalAutoSleep:
        return 'Normal auto-sleep';
      case AodStatus.unsupported:
        return 'Unsupported';
    }
  }

  String get modeExplanation {
    switch (status) {
      case AodStatus.chargingKeepOn:
        return 'Charging keep-on is on. The screen stays on while the '
            'device is charging or the battery is full. Unplugging '
            'restores normal auto-sleep. This is not system Always On '
            'Display.';
      case AodStatus.manualKeepOn:
        return 'Manual keep-on is on. The screen stays on while this app '
            'is open, including when the device is not charging. This is '
            'not system Always On Display.';
      case AodStatus.normalAutoSleep:
        return 'Normal auto-sleep is on. The screen is not being kept on, '
            'so the system can turn it off as usual.';
      case AodStatus.unsupported:
        return 'Unsupported. This platform does not keep the screen on. '
            'System sleep is unchanged.';
    }
  }

  /// Platform rules. Shown even when the current mode is normal auto-sleep,
  /// so iOS charging-only and foreground-only limits are not only comments.
  String get limitsExplanation {
    if (platform == AodPlatformKind.ios) {
      if (status == AodStatus.manualKeepOn) {
        return 'iOS limit: manual keep-on works only while this app is in '
            'the foreground. Locking the screen or leaving the app lets '
            'iOS sleep. iOS has no system Always On Display API.';
      }
      return 'iOS limits: charging or full battery only, and foreground '
          'only. The screen stays on only while this app is open and the '
          'device is charging or full. Unplugging restores normal '
          'auto-sleep. Leaving the app or locking the screen lets iOS '
          'sleep. The lock screen is not kept on. iOS has no system '
          'Always On Display API.';
    }
    if (platform == AodPlatformKind.android) {
      if (status == AodStatus.manualKeepOn) {
        return 'Android limit: manual keep-on works only while this app '
            'is in the foreground. Leaving the app restores normal '
            'auto-sleep. This is an app wake lock, not system Always On '
            'Display.';
      }
      return 'Android fallback: charging or full battery only, and '
          'foreground only. While this app is open and the device is '
          'charging or full, an app wake lock keeps the screen on. '
          'Unplugging or leaving the app restores normal auto-sleep. '
          'This is not system Always On Display.';
    }
    return 'Desktop and other non-phone platforms are unsupported. This '
        'app does not keep the screen on here, and it does not provide '
        'Always On Display. The operating system decides when to sleep.';
  }

  /// Short mode name for the strip under the clock.
  String get clockModeLine => modeLabel;

  /// Short limits for the strip under the clock.
  String get clockLimitsLine {
    if (platform == AodPlatformKind.desktop ||
        platform == AodPlatformKind.other) {
      return 'This platform does not keep the screen on';
    }
    if (status == AodStatus.unsupported) {
      return 'Keep-on is not available here';
    }
    if (status == AodStatus.manualKeepOn) {
      if (platform == AodPlatformKind.ios) {
        return 'Foreground only. Not on the lock screen';
      }
      return 'Foreground only. Not system AOD';
    }
    if (platform == AodPlatformKind.ios) {
      return 'Charging or full only. Foreground only. Not on the lock screen';
    }
    return 'Charging or full only. Foreground only. Not system AOD';
  }

  /// All user-facing sentences, for tests that the copy stays honest.
  String get visibleCopy => [
        systemAodHeadline,
        systemAodExplanation,
        modeLabel,
        modeExplanation,
        limitsExplanation,
        clockModeLine,
        clockLimitsLine,
      ].join(' ');
}
