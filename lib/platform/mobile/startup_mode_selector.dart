import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:pixel_things/plugins/plugin_interface.dart';

/// Available startup display modes for "load lag" style random selection.
/// Each mode corresponds to either clock-only or a visual effect plugin.
enum StartupMode {
  clockOnly,       // Plain clock display
  fire,            // Fire effect
  matrix,          // Matrix rain effect
  rainbow,         // Rainbow effect
  gameOfLife,      // Conway's Game of Life
  worm,            // Worm effect
  plasma,          // Plasma effect
  starfield,       // Starfield effect
  snow,            // Snow effect
  bouncingBall,    // Bouncing ball effect
  fireworks,       // Fireworks effect
  ripple,          // Ripple effect
}

/// Maps StartupMode to plugin IDs used by PluginManager.
extension StartupModeExtension on StartupMode {
  String? get pluginId {
    switch (this) {
      case StartupMode.clockOnly:
        return null; // No plugin, just clock
      case StartupMode.fire:
        return 'fire_effect';
      case StartupMode.matrix:
        return 'matrix_effect';
      case StartupMode.rainbow:
        return 'rainbow_effect';
      case StartupMode.gameOfLife:
        return 'game_of_life';
      case StartupMode.worm:
        return 'worm';
      case StartupMode.plasma:
        return 'plasma';
      case StartupMode.starfield:
        return 'starfield';
      case StartupMode.snow:
        return 'snow';
      case StartupMode.bouncingBall:
        return 'bouncing_ball';
      case StartupMode.fireworks:
        return 'fireworks';
      case StartupMode.ripple:
        return 'ripple';
    }
  }

  String get displayName {
    switch (this) {
      case StartupMode.clockOnly:
        return 'Clock Only';
      case StartupMode.fire:
        return 'Fire';
      case StartupMode.matrix:
        return 'Matrix';
      case StartupMode.rainbow:
        return 'Rainbow';
      case StartupMode.gameOfLife:
        return 'Game of Life';
      case StartupMode.worm:
        return 'Worm';
      case StartupMode.plasma:
        return 'Plasma';
      case StartupMode.starfield:
        return 'Starfield';
      case StartupMode.snow:
        return 'Snow';
      case StartupMode.bouncingBall:
        return 'Bouncing Ball';
      case StartupMode.fireworks:
        return 'Fireworks';
      case StartupMode.ripple:
        return 'Ripple';
    }
  }
}

/// Randomly selects a startup display mode on each app launch ("load lag" style).
/// 
/// This class is responsible for:
/// - Randomly selecting a mode from the available set on each launch
/// - Logging the selected mode for debugging
/// - Providing the selected mode to be applied by the app
class StartupModeSelector {
  static final Random _random = Random();
  static StartupMode? _selectedMode;

  /// Selects a random startup mode. Called once per app launch.
  /// Does not persist the selection - re-rolls every app open.
  static StartupMode selectRandomMode({List<PluginInfo>? availablePlugins}) {
    final modes = StartupMode.values;
    final index = _random.nextInt(modes.length);
    _selectedMode = modes[index];

    debugPrint('═══════════════════════════════════════════════════════');
    debugPrint('🎲 Startup Mode Selector (Load Lag Style)');
    debugPrint('   Selected mode: ${_selectedMode!.displayName}');
    debugPrint('   Plugin ID: ${_selectedMode!.pluginId ?? "(clock only)"}');
    debugPrint('   Mode index: $index / ${modes.length - 1}');
    debugPrint('═══════════════════════════════════════════════════════');

    return _selectedMode!;
  }

  /// Gets the currently selected startup mode.
  /// Returns null if selectRandomMode() hasn't been called yet.
  static StartupMode? get selectedMode => _selectedMode;

  /// Returns true if the selected mode requires activating a plugin effect.
  static bool get hasPluginEffect => _selectedMode?.pluginId != null;

  /// Gets the plugin ID for the selected mode, or null for clock-only mode.
  static String? get selectedPluginId => _selectedMode?.pluginId;

  /// Resets the selected mode (mainly for testing purposes).
  @visibleForTesting
  static void reset() {
    _selectedMode = null;
  }
}
