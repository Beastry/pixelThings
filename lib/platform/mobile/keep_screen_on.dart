import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:pixel_things/platform/platform_utils.dart';
import 'package:pixel_things/platform/battery_service.dart';

/// AOD (Always On Display) mode status for the app.
enum AodStatus {
  /// Screen is kept on because device is charging
  chargingKeepOn,
  /// Screen is kept on manually (user/app requested)
  manualKeepOn,
  /// Normal auto-sleep behavior restored
  normalAutoSleep,
  /// Platform doesn't support AOD features
  unsupported,
}

/// Manages screen wake lock with AOD-like behavior.
/// 
/// On Android/iOS mobile platforms:
/// - Keeps screen on while charging (simulating AOD behavior)
/// - Restores normal auto-sleep when unplugged
/// - Logs state changes for debugging
/// 
/// Platform notes:
/// - Android: Uses WakeLock. True system AOD requires device manufacturer
///   support and is not accessible via standard Flutter APIs. This provides
///   app-level screen-on while the app is in foreground.
/// - iOS: Uses idleTimerDisabled. iOS has no system-level AOD API.
///   Screen stays on while charging and app is in foreground.
///   When app is backgrounded or screen locked, iOS will sleep normally.
class KeepScreenOn {
  static StreamSubscription<BatteryInfo>? _batterySubscription;
  static AodStatus _currentStatus = AodStatus.normalAutoSleep;
  static bool _aodModeEnabled = false;
  static bool _manualOverride = false;

  /// Gets the current AOD status.
  static AodStatus get currentStatus => _currentStatus;

  /// Returns true if AOD mode is currently active.
  static bool get isAodModeActive => _aodModeEnabled;

  /// Enables screen wake lock (manual mode, ignores charging state).
  static Future<void> enable() async {
    if (PlatformUtils.isMobile) {
      await WakelockPlus.enable();
      _manualOverride = true;
      _currentStatus = AodStatus.manualKeepOn;
      debugPrint('[KeepScreenOn] Manual screen-on enabled');
    }
  }

  /// Disables screen wake lock and restores normal auto-sleep.
  static Future<void> disable() async {
    if (PlatformUtils.isMobile) {
      await WakelockPlus.disable();
      _manualOverride = false;
      _currentStatus = AodStatus.normalAutoSleep;
      debugPrint('[KeepScreenOn] Screen-on disabled, normal auto-sleep restored');
    }
  }

  /// Checks if screen wake lock is currently enabled.
  static Future<bool> isEnabled() async {
    if (PlatformUtils.isMobile) {
      return await WakelockPlus.enabled;
    }
    return false;
  }

  /// Initializes AOD-like mode that keeps screen on while charging.
  /// 
  /// When enabled:
  /// - Screen stays on while device is charging or battery is full
  /// - Screen returns to normal auto-sleep when unplugged
  /// 
  /// Platform behavior:
  /// - Android: Keeps screen on via WakeLock while charging. No true system
  ///   AOD (requires OEM support). Falls back to charging-only keep-on.
  /// - iOS: Keeps screen on via idleTimerDisabled while charging. iOS has
  ///   no system AOD API. Screen-on only works while app is in foreground.
  ///   When backgrounded or locked, iOS manages sleep normally.
  static Future<void> initializeAodMode() async {
    if (!PlatformUtils.isMobile) {
      _currentStatus = AodStatus.unsupported;
      debugPrint('[KeepScreenOn] AOD mode not supported on this platform');
      return;
    }

    _aodModeEnabled = true;
    debugPrint('═══════════════════════════════════════════════════════');
    debugPrint('🔋 AOD Mode Initialized');
    debugPrint('   Platform: ${Platform.isAndroid ? "Android" : "iOS"}');
    if (Platform.isAndroid) {
      debugPrint('   Note: True system AOD requires device OEM support.');
      debugPrint('         Using app-level screen-on while charging.');
    } else if (Platform.isIOS) {
      debugPrint('   Note: iOS has no system AOD API.');
      debugPrint('         Screen-on works only while app is in foreground.');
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

    final isCharging = info.status == BatteryStatus.charging || 
                       info.status == BatteryStatus.full;

    if (isCharging) {
      await WakelockPlus.enable();
      _currentStatus = AodStatus.chargingKeepOn;
      debugPrint('[KeepScreenOn] Charging detected - screen kept on (AOD mode)');
      debugPrint('   Battery: ${info.level}% | Status: ${info.status.name}');
    } else {
      await WakelockPlus.disable();
      _currentStatus = AodStatus.normalAutoSleep;
      debugPrint('[KeepScreenOn] Not charging - normal auto-sleep restored');
      debugPrint('   Battery: ${info.level}% | Status: ${info.status.name}');
    }
  }

  /// Disables AOD mode and restores normal auto-sleep behavior.
  /// Call this when leaving the clock scene or when the app is backgrounded
  /// to prevent unexpected battery drain.
  static Future<void> disableAodMode() async {
    if (!_aodModeEnabled) return;

    _aodModeEnabled = false;
    _batterySubscription?.cancel();
    _batterySubscription = null;

    if (!_manualOverride) {
      await WakelockPlus.disable();
      _currentStatus = AodStatus.normalAutoSleep;
    }

    debugPrint('[KeepScreenOn] AOD mode disabled, normal auto-sleep restored');
  }

  /// Cleans up resources. Call this when the app is disposed.
  static void dispose() {
    _batterySubscription?.cancel();
    _batterySubscription = null;
    _aodModeEnabled = false;
    _manualOverride = false;
  }
}
