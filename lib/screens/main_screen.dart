import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/providers/app_state.dart';
import 'package:pixel_things/providers/module_provider.dart';
import 'package:pixel_things/providers/settings_provider.dart';
import 'package:pixel_things/core/models/display_module.dart';
import 'package:pixel_things/widgets/pixel_canvas.dart';
import 'package:pixel_things/widgets/pixel_cat_view.dart';
import 'package:pixel_things/screens/settings_screen.dart';
import 'package:pixel_things/core/utils/color_utils.dart';
import 'package:pixel_things/core/sprites/cat_animation_state.dart';
import 'package:pixel_things/platform/platform_utils.dart';
import 'package:pixel_things/platform/mobile/keep_screen_on.dart';
import 'package:pixel_things/platform/desktop/screensaver_handler.dart';

class MainScreen extends ConsumerStatefulWidget {
  /// Plugin ID to activate on startup (from random startup mode selection).
  /// If null, displays clock-only mode.
  final String? initialPluginId;

  const MainScreen({super.key, this.initialPluginId});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> with WidgetsBindingObserver {
  bool _showSettings = false;
  bool _hasAppliedInitialPlugin = false;
  bool _mobileKeptOn = false;
  bool _screensaverIdle = false;
  StreamSubscription<ScreensaverState>? _screensaverSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _screensaverSub = ScreensaverHandler.instance.stateStream.listen((state) {
      _screensaverIdle = state == ScreensaverState.active;
      _pushKeptOn();
    });
    _initPlatform();
    _initCat();
  }

  @override
  void dispose() {
    _screensaverSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    if (PlatformUtils.isMobile) {
      KeepScreenOn.disableAodMode();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (PlatformUtils.isMobile) {
      _handleAppLifecycleChange(state);
    }
  }

  void _handleAppLifecycleChange(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        // App returned to foreground - re-enable AOD mode
        KeepScreenOn.initializeAodMode();
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        // App going to background - disable AOD to prevent battery drain
        // iOS limitation: screen-on only works while app is in foreground
        KeepScreenOn.disableAodMode();
        break;
      default:
        break;
    }
  }

  Future<void> _initPlatform() async {
    // Apply initial plugin from random startup mode selection
    if (widget.initialPluginId != null && !_hasAppliedInitialPlugin) {
      _hasAppliedInitialPlugin = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final appState = ref.read(appStateProvider);
        appState.activatePlugin(widget.initialPluginId!);
      });
    }
  }

  /// Reads the existing wake lock and screensaver state. Does not enable
  /// or disable keep-screen-on. A later keep-on change goes through
  /// setScreenKeptOn, which leaves an in-progress startup walk running.
  Future<void> _initCat() async {
    await ref.read(settingsProvider.notifier).initialize();
    if (!mounted) return;
    final settings = ref.read(settingsProvider);
    ref.read(appStateProvider).setCatSettings(
          showDecoration: settings.showCatDecoration,
          showLoading: settings.showCatLoading,
          showIdle: settings.showCatIdle,
        );
    _mobileKeptOn = await KeepScreenOn.isEnabled();
    if (!mounted) return;
    _pushKeptOn();
    ref.read(appStateProvider).startCatLoading();
  }

  void _pushKeptOn() {
    ref
        .read(appStateProvider)
        .setScreenKeptOn(_mobileKeptOn || _screensaverIdle);
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(appStateProvider);
    final moduleSettings = ref.watch(moduleProvider);
    _syncModules(appState, moduleSettings);

    return Scaffold(
      backgroundColor: PixelColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          _updateMatrixSize(constraints, appState);

          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _showSettings
                ? SettingsScreen(
                    key: const ValueKey('settings'),
                    onBack: () => setState(() => _showSettings = false),
                  )
                : _buildMainContent(appState),
          );
        },
      ),
    );
  }

  void _syncModules(AppState appState, ModuleSettings moduleSettings) {
    final renders = <ModuleType, ModuleRenderData>{};
    final cached = ref.read(moduleProvider.notifier).cachedData;
    for (final module in moduleSettings.enabledModules) {
      final data = cached[module.type];
      if (data == null) continue;
      renders[module.type] = ModuleRenderData(
        text: data.displayText,
        isError: data.isError,
        isPlaceholder: data.isPlaceholder,
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      appState.syncEnabledModules(moduleSettings.enabledModules, renders);
    });
  }

  void _updateMatrixSize(BoxConstraints constraints, AppState appState) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final screenWidth = constraints.maxWidth;
      final screenHeight = constraints.maxHeight;

      const targetRowHeight = 50.0;
      final rows = (screenHeight / targetRowHeight).clamp(8, 24).toInt();
      final pixelSize = screenHeight / rows;
      final cols = (screenWidth / pixelSize).clamp(32, 128).toInt();

      if (appState.matrix.width != cols || appState.matrix.height != rows) {
        appState.updateMatrixSize(cols, rows);
      }
    });
  }

  Widget _buildMainContent(AppState appState) {
    return KeyboardListener(
      focusNode: FocusNode()..requestFocus(),
      onKeyEvent: _handleKeyEvent,
      child: GestureDetector(
        onTap: () => appState.cycleNextEffect(),
        onDoubleTap: () => appState.deactivatePlugin(),
        onLongPress: () => setState(() => _showSettings = true),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  PixelCanvas(
                    matrix: appState.matrix,
                    pixelGap: 2.0,
                  ),
                  if (appState.activePluginName != null)
                    Positioned(
                      right: 16,
                      bottom: 16,
                      child: Text(
                        appState.activePluginName!,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  if (PlatformUtils.isDesktop)
                    Positioned(
                      left: 16,
                      bottom: 16,
                      child: Text(
                        'Space: Toggle Effect | Esc: Clock Only | S: Settings',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.3),
                          fontSize: 10,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (appState.catStripVisible)
              PixelCatStrip(
                pose: appState.catState.currentPose,
                walkOffset: appState.catState.positionX,
                walking: appState.catState.mode == CatAnimationMode.loading,
                idlePhase: appState.catState.idlePhase,
              ),
          ],
        ),
      ),
    );
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      final appState = ref.read(appStateProvider);

      switch (event.logicalKey) {
        case LogicalKeyboardKey.space:
          appState.cycleNextEffect();
          break;
        case LogicalKeyboardKey.escape:
          if (_showSettings) {
            setState(() => _showSettings = false);
          } else {
            appState.deactivatePlugin();
          }
          break;
        case LogicalKeyboardKey.keyS:
          setState(() => _showSettings = !_showSettings);
          break;
        case LogicalKeyboardKey.arrowRight:
          appState.cycleNextEffect();
          break;
        case LogicalKeyboardKey.arrowLeft:
          // Could add previous effect here
          break;
        default:
          break;
      }
    }
  }
}
