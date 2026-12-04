import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:pixel_things/platform/platform_utils.dart';
import 'package:pixel_things/platform/battery_service.dart';
import 'package:pixel_things/platform/mobile/aod_fallback_info.dart';

/// Keeps the screen on while charging, and tells the UI which fallback is active.
///
/// This is not system Always On Display. Third-party Android apps have no
/// public system AOD API, and iOS has none. The observable behavior is:
/// - Android and iOS: app-level keep-on while charging or full, and only
///   while this app is in the foreground. Unplugging or leaving the app
///   restores normal auto-sleep.
/// - Desktop and other platforms: [AodStatus.unsupported]. No wake lock.
///
/// [statusListenable] is what the clock strip and settings card observe.
/// [isEnabled] is unchanged so the pixel cat can keep reading the real
/// wake lock and nothing else.
class KeepScreenOn {
  static StreamSubscription<BatteryInfo>? _batterySubscription;
  static final ValueNotifier<AodStatus> _status =
      ValueNotifier<AodStatus>(_initialStatus());
  static bool _aodModeEnabled = false;
  static bool _manualOverride = false;

  /// Fires when the visible mode changes.
  static ValueListenable<AodStatus> get statusListenable => _status;

  /// Current fallback mode. Desktop starts as [AodStatus.unsupported]
  /// even before [initializeAodMode] runs.
  static AodStatus get currentStatus => _status.value;

  /// Platform used to phrase the limits in the UI.
  static AodPlatformKind get platformKind {
    if (PlatformUtils.isAndroid) return AodPlatformKind.android;
    if (PlatformUtils.isIOS) return AodPlatformKind.ios;
    if (PlatformUtils.isDesktop) return AodPlatformKind.desktop;
    return AodPlatformKind.other;
  }

  /// Snapshot the settings card and clock strip display.
  static AodFallbackInfo get fallbackInfo => AodFallbackInfo(
        status: currentStatus,
        platform: platformKind,
      );

  /// True after [initializeAodMode] on a phone, until [disableAodMode].
  static bool get isAodModeActive => _aodModeEnabled;

  static AodStatus _initialStatus() {
    if (!PlatformUtils.isMobile) return AodStatus.unsupported;
    return AodStatus.normalAutoSleep;
  }

  static void _setStatus(AodStatus status) {
    if (_status.value == status) return;
    _status.value = status;
    final info = fallbackInfo;
    debugPrint(
      '[KeepScreenOn] Visible mode: ${info.modeLabel}. '
      'System AOD: ${info.systemAodHeadline}.',
    );
  }

  /// Enables screen wake lock (manual mode, ignores charging state).
  static Future<void> enable() async {
    if (PlatformUtils.isMobile) {
      await WakelockPlus.enable();
      _manualOverride = true;
      _setStatus(AodStatus.manualKeepOn);
      debugPrint('[KeepScreenOn] Manual screen-on enabled');
    }
  }

  /// Disables screen wake lock and restores normal auto-sleep.
  static Future<void> disable() async {
    if (PlatformUtils.isMobile) {
      await WakelockPlus.disable();
      _manualOverride = false;
      _setStatus(AodStatus.normalAutoSleep);
      debugPrint('[KeepScreenOn] Screen-on disabled, normal auto-sleep restored');
    }
  }

  /// Checks if screen wake lock is currently enabled.
  ///
  /// The pixel cat reads this and only this. Desktop returns false.
  static Future<bool> isEnabled() async {
    if (PlatformUtils.isMobile) {
      return await WakelockPlus.enabled;
    }
    return false;
  }

  /// Starts the charging keep-on fallback.
  ///
  /// When enabled on Android or iOS:
  /// - Screen stays on while the device is charging or the battery is full
  /// - Screen returns to normal auto-sleep when unplugged
  ///
  /// The app does not call a system AOD API. On desktop this records
  /// [AodStatus.unsupported] and does not take a wake lock.
  static Future<void> initializeAodMode() async {
    if (!PlatformUtils.isMobile) {
      _aodModeEnabled = false;
      _setStatus(AodStatus.unsupported);
      debugPrint(
        '[KeepScreenOn] Keep-on is unsupported on this platform. '
        'System AOD is not available.',
      );
      return;
    }

    _aodModeEnabled = true;
    debugPrint('═══════════════════════════════════════════════════════');
    debugPrint('🔋 Charging keep-on fallback initialized');
    debugPrint('   Platform: ${Platform.isAndroid ? "Android" : "iOS"}');
    debugPrint('   System AOD: not available in this app.');
    if (Platform.isAndroid) {
      debugPrint('   There is no public system AOD API for third-party apps.');
      debugPrint('   Using an app wake lock while charging, in the foreground.');
    } else if (Platform.isIOS) {
      debugPrint('   iOS has no system AOD API.');
      debugPrint('   Charging or full only, and only while this app is open.');
      debugPrint('   Locking the screen or leaving the app lets iOS sleep.');
    }
    debugPrint('═══════════════════════════════════════════════════════');

    // Initialize battery service and listen for changes
    await BatteryService.instance.initialize();

    // Apply initial state based on current battery status
    await _updateScreenStateFromBattery(BatteryService.instance.currentInfo);

    // Listen for battery state changes
    _batterySubscription?.cancel();
    _batterySubscription = BatteryService.instance.onBatteryChanged.listen(
      _updateScreenStateFromBattery,
    );
  }

  /// Updates screen wake state based on battery charging status.
  static Future<void> _updateScreenStateFromBattery(BatteryInfo info) async {
    if (!_aodModeEnabled || _manualOverride) return;

    final next = aodStatusForBattery(info.status);

    if (next == AodStatus.chargingKeepOn) {
      await WakelockPlus.enable();
      _setStatus(AodStatus.chargingKeepOn);
      debugPrint('[KeepScreenOn] Charging detected - charging keep-on');
      debugPrint('   Battery: ${info.level}% | Status: ${info.status.name}');
      debugPrint('   System AOD: not available. App wake lock only.');
    } else {
      await WakelockPlus.disable();
      _setStatus(AodStatus.normalAutoSleep);
      debugPrint('[KeepScreenOn] Not charging - normal auto-sleep restored');
      debugPrint('   Battery: ${info.level}% | Status: ${info.status.name}');
    }
  }

  /// Disables the charging fallback and restores normal auto-sleep.
  ///
  /// Called when leaving the clock scene or when the app is backgrounded
  /// so keep-on does not continue out of the foreground.
  static Future<void> disableAodMode() async {
    if (!_aodModeEnabled) return;

    _aodModeEnabled = false;
    _batterySubscription?.cancel();
    _batterySubscription = null;

    if (!_manualOverride) {
      await WakelockPlus.disable();
      _setStatus(AodStatus.normalAutoSleep);
    }

    debugPrint('[KeepScreenOn] Charging keep-on disabled, normal auto-sleep restored');
  }

  /// Cleans up resources. Call this when the app is disposed.
  static void dispose() {
    _batterySubscription?.cancel();
    _batterySubscription = null;
    _aodModeEnabled = false;
    _manualOverride = false;
  }
}
