import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/core/models/pixel_matrix.dart';
import 'package:pixel_things/core/models/display_state.dart';
import 'package:pixel_things/core/models/clock_layout.dart';
import 'package:pixel_things/core/models/app_settings.dart';
import 'package:pixel_things/core/models/display_module.dart';
import 'package:pixel_things/core/fonts/pixel_font.dart';
import 'package:pixel_things/core/fonts/clock_face_placement.dart';
import 'package:pixel_things/core/utils/color_utils.dart';
import 'package:pixel_things/core/utils/date_utils.dart';
import 'package:pixel_things/core/sprites/cat_animation_state.dart';
import 'package:pixel_things/plugins/plugin_manager.dart';
import 'package:pixel_things/plugins/plugin_interface.dart';
export 'package:pixel_things/plugins/plugin_manager.dart' show BlendMode;

class AppState extends ChangeNotifier {
  final PluginManager _pluginManager = PluginManager();

  int _matrixWidth = 64;
  int _matrixHeight = 16;
  late PixelMatrix _matrix;
  DisplayState _displayState = const DisplayState();
  ClockLayout _clockLayout = const ClockLayout();
  bool _colonVisible = true;
  String _currentTime = '';
  String _currentSeconds = '';
  String _currentDate = '';
  int _dayOfWeek = 1;
  Timer? _timer;
  DateTime _lastUpdate = DateTime.now();

  // 日期显示设置
  DateDisplayMode _dateDisplayMode = DateDisplayMode.hidden;
  DateFormat _dateFormat = DateFormat.mmdd;
  bool _showWeekday = true;
  int _dateAlternateSeconds = 5;
  bool _showingDate = false; // 交替模式时：true=显示日期，false=显示时间
  int _alternateTimer = 0;

  // 动画相关
  double _layoutAnimationProgress = 0.0;
  ClockDisplayMode _targetLayoutMode = ClockDisplayMode.centered;
  static const _layoutAnimationDuration = 300; // ms

  // Module cycling. Empty until the settings screen syncs a saved list,
  // so the first frame still shows the clock instead of a blank matrix.
  bool _modulesSynced = false;
  List<ModuleState> _enabledModules = [];
  int _currentModuleIndex = 0;
  int _moduleCycleTimer = 0;
  static const int _moduleCycleDuration = 3000;
  final Map<ModuleType, ModuleRenderData> _moduleRender = {};

  // Pixel cat state. This is a placeholder character, not a product mascot.
  final CatAnimationState _catState = CatAnimationState();
  bool _showCatDecoration = true;
  bool _showCatLoading = true;
  bool _showCatIdle = true;
  bool _isScreenKeptOn = false;
  bool _loadingAnimationStarted = false;

  AppState() {
    _matrix = PixelMatrix(width: _matrixWidth, height: _matrixHeight);
    _startClockUpdate();
  }

  PixelMatrix get matrix => _matrix;
  DisplayState get displayState => _displayState;
  ClockLayout get clockLayout => _clockLayout;
  String? get activePluginName => _pluginManager.getActivePluginName();
  List<PluginInfo> get availablePlugins => _pluginManager.getAvailablePlugins();
  String? get activePluginId => _pluginManager.activePluginId;
  DateDisplayMode get dateDisplayMode => _dateDisplayMode;
  bool get showingDate => _showingDate;
  List<ModuleState> get enabledModules => _enabledModules;
  int get currentModuleIndex => _currentModuleIndex;
  ModuleState? get currentModule => 
      _enabledModules.isNotEmpty ? _enabledModules[_currentModuleIndex] : null;

  void syncEnabledModules(
    List<ModuleState> modules,
    Map<ModuleType, ModuleRenderData> renders,
  ) {
    final sameList = _sameEnabledModules(_enabledModules, modules);
    var sameRender = _moduleRender.length == renders.length;
    if (sameRender) {
      for (final entry in renders.entries) {
        final current = _moduleRender[entry.key];
        if (current == null ||
            current.text != entry.value.text ||
            current.isError != entry.value.isError ||
            current.isPlaceholder != entry.value.isPlaceholder) {
          sameRender = false;
          break;
        }
      }
    }

    if (_modulesSynced && sameList && sameRender) return;

    _modulesSynced = true;
    if (!sameList) {
      _enabledModules = List<ModuleState>.from(modules);
      if (_enabledModules.isEmpty) {
        _currentModuleIndex = 0;
      } else if (_currentModuleIndex >= _enabledModules.length) {
        _currentModuleIndex = 0;
      }
    }
    _moduleRender
      ..clear()
      ..addAll(renders);
    notifyListeners();
  }

  bool _sameEnabledModules(List<ModuleState> a, List<ModuleState> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].type != b[i].type || a[i].order != b[i].order) return false;
    }
    return true;
  }

  // Cat state getters
  CatAnimationState get catState => _catState;
  bool get showCatDecoration => _showCatDecoration;
  bool get showCatLoading => _showCatLoading;
  bool get showCatIdle => _showCatIdle;
  bool get isScreenKeptOn => _isScreenKeptOn;

  void setDateDisplaySettings({
    DateDisplayMode? mode,
    DateFormat? format,
    bool? showWeekday,
    int? alternateSeconds,
  }) {
    if (mode != null) _dateDisplayMode = mode;
    if (format != null) _dateFormat = format;
    if (showWeekday != null) _showWeekday = showWeekday;
    if (alternateSeconds != null) _dateAlternateSeconds = alternateSeconds;
    notifyListeners();
  }

  void setCatSettings({
    bool? showDecoration,
    bool? showLoading,
    bool? showIdle,
  }) {
    if (showDecoration != null) _showCatDecoration = showDecoration;
    if (showLoading != null) _showCatLoading = showLoading;
    if (showIdle != null) _showCatIdle = showIdle;
    _applyResolvedMode();
    notifyListeners();
  }

  /// Records keep-screen-on / screensaver idle from the existing platform
  /// hooks. Does not enable or disable the wake lock.
  void setScreenKeptOn(bool keptOn) {
    _isScreenKeptOn = keptOn;
    _syncCatMode();
    notifyListeners();
  }

  void startCatLoading() {
    if (!_showCatLoading || _loadingAnimationStarted) return;
    _loadingAnimationStarted = true;
    _catState.startLoading();
    notifyListeners();
  }

  bool get catStripVisible {
    switch (_catState.mode) {
      case CatAnimationMode.loading:
        return _showCatLoading;
      case CatAnimationMode.idle:
        return _showCatIdle;
      case CatAnimationMode.decoration:
        return _showCatDecoration;
      case CatAnimationMode.none:
        return false;
    }
  }

  void _syncCatMode() {
    _applyResolvedMode();
  }

  void _applyResolvedMode() {
    final next = resolveCatMode(
      current: _catState.mode,
      showDecoration: _showCatDecoration,
      showLoading: _showCatLoading,
      showIdle: _showCatIdle,
      screenKeptOn: _isScreenKeptOn,
    );
    if (next == _catState.mode) return;
    switch (next) {
      case CatAnimationMode.loading:
        break;
      case CatAnimationMode.idle:
        _catState.startIdle();
        break;
      case CatAnimationMode.decoration:
        _catState.setDecoration();
        break;
      case CatAnimationMode.none:
        _catState.stop();
        break;
    }
  }

  void updateMatrixSize(int width, int height) {
    _matrixWidth = width;
    _matrixHeight = height;
    _matrix = PixelMatrix(width: width, height: height);
    _updateDisplay(0);
    notifyListeners();
  }

  void _startClockUpdate() {
    _timer?.cancel();
    _timer = Timer.periodic(
      Duration(milliseconds: _pluginManager.isPluginActive ? 33 : 500),
      (_) {
        final now = DateTime.now();
        final deltaTime = now.difference(_lastUpdate).inMilliseconds;
        _lastUpdate = now;

        _updateTime();
        _updateLayoutAnimation(deltaTime);
        _updateDisplay(deltaTime);

        if (!_pluginManager.isPluginActive) {
          _colonVisible = !_colonVisible;
        }
        notifyListeners();
      },
    );
  }

  void _updateLayoutAnimation(int deltaTime) {
    final targetProgress = _targetLayoutMode == ClockDisplayMode.miniTopLeft ? 1.0 : 0.0;
    
    if (_layoutAnimationProgress != targetProgress) {
      final step = deltaTime / _layoutAnimationDuration;
      
      if (_layoutAnimationProgress < targetProgress) {
        _layoutAnimationProgress = (_layoutAnimationProgress + step).clamp(0.0, 1.0);
      } else {
        _layoutAnimationProgress = (_layoutAnimationProgress - step).clamp(0.0, 1.0);
      }
      
      _clockLayout = _clockLayout.copyWith(
        animationProgress: _layoutAnimationProgress,
        mode: _layoutAnimationProgress > 0.5 ? ClockDisplayMode.miniTopLeft : ClockDisplayMode.centered,
        showSeconds: _layoutAnimationProgress < 0.5,
        showWeekIndicator: _layoutAnimationProgress < 0.5,
      );
    }
  }

  void _setTargetLayoutMode(ClockDisplayMode mode) {
    _targetLayoutMode = mode;
  }

  void _updateTime() {
    final now = DateTime.now();
    _currentTime = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    _currentSeconds = now.second.toString().padLeft(2, '0');
    _dayOfWeek = now.weekday;
    
    // 更新日期字符串
    _currentDate = DateFormatUtils.formatDateWithWeekday(
      now,
      _dateFormat,
      showWeekday: _showWeekday,
    );

    // 处理交替显示计时器
    if (_dateDisplayMode == DateDisplayMode.alternate) {
      _alternateTimer += _pluginManager.isPluginActive ? 33 : 500;
      if (_alternateTimer >= _dateAlternateSeconds * 1000) {
        _alternateTimer = 0;
        _showingDate = !_showingDate;
      }
    } else {
      _showingDate = false;
      _alternateTimer = 0;
    }

    // Handle module cycling
    if (_enabledModules.length > 1 && !_pluginManager.isPluginActive) {
      _moduleCycleTimer += 500;
      if (_moduleCycleTimer >= _moduleCycleDuration) {
        _moduleCycleTimer = 0;
        _currentModuleIndex = (_currentModuleIndex + 1) % _enabledModules.length;
      }
    }
  }

  void _updateDisplay(int deltaTime) {
    _matrix.clear();

    _catState.update(deltaTime);

    if (_catState.loadingComplete) {
      _catState.loadingComplete = false;
      _syncCatMode();
    }

    switch (_displayState.mode) {
      case DisplayMode.clockOnly:
        _renderClockOnly();
        break;
      case DisplayMode.clockWithInfo:
        _renderClockOnly();
        break;
      case DisplayMode.effectWithClock:
        _renderEffectWithClock(deltaTime);
        break;
    }

  }

  void _renderClockOnly() {
    if (!_modulesSynced) {
      _renderDateTimeClock();
      return;
    }
    if (_enabledModules.isEmpty) {
      _renderInfoText('NO MOD', isPlaceholder: true);
      return;
    }

    final index = _currentModuleIndex.clamp(0, _enabledModules.length - 1);
    final module = _enabledModules[index];
    if (module.type == ModuleType.dateTime) {
      _renderDateTimeClock();
      return;
    }

    final render = _moduleRender[module.type];
    _renderInfoText(
      render?.text ?? '---',
      isError: render?.isError ?? false,
      isPlaceholder: render?.isPlaceholder ?? true,
    );
  }

  void _renderDateTimeClock() {
    final progress = _clockLayout.animationProgress;
    final showDate = _dateDisplayMode == DateDisplayMode.alternate && _showingDate;
    final displayText = showDate
        ? _currentDate
        : (_colonVisible ? _currentTime : _currentTime.replaceAll(':', ' '));
    final largeMatrix = PixelFont.renderLargeText(displayText, PixelColors.timeColor);
    final smallMatrix = PixelFont.renderSmallText(_currentTime, PixelColors.timeColor);
    final secondsMatrix = PixelFont.renderSmallText(_currentSeconds, PixelColors.secondsColor);

    final centered = ClockFacePlacement.centered(
      matrixWidth: _matrixWidth,
      matrixHeight: _matrixHeight,
      largeWidth: largeMatrix.width,
      secondsWidth: secondsMatrix.width,
      smallWidth: smallMatrix.width,
      wantSeconds: _clockLayout.showSeconds && !showDate,
      wantWeek: _clockLayout.showWeekIndicator,
    );
    final corner = ClockFacePlacement.corner(
      matrixWidth: _matrixWidth,
      matrixHeight: _matrixHeight,
      smallWidth: smallMatrix.width,
    );

    final currentX =
        (centered.originX * (1 - progress) + corner.originX * progress).round();
    final currentY =
        (centered.originY * (1 - progress) + corner.originY * progress).round();

    if (progress < 0.5) {
      final opacity = 1.0 - progress * 2;
      final face = centered.useLargeFace ? largeMatrix : smallMatrix;
      _stampScaled(face, currentX, currentY, centered.scale, opacity);
      if (centered.drawSeconds) {
        _stampScaled(
          secondsMatrix,
          currentX + centered.secondsDx,
          currentY + centered.secondsDy,
          centered.secondsScale,
          opacity,
        );
      }
      if (centered.drawWeek) {
        _renderWeekIndicator(
          currentY + centered.weekDy,
          centered.weekScale,
          opacity,
        );
      }
    } else {
      final opacity = (progress - 0.5) * 2;
      _stampScaled(smallMatrix, currentX, currentY, corner.scale, opacity);
    }
  }

  void _renderWeekIndicator(int y, int scale, [double opacity = 1.0]) {
    const dotSpacing = 3;
    final step = dotSpacing * scale;
    final totalWidth = (7 * dotSpacing - 1) * scale;
    final startX = (_matrixWidth - totalWidth) ~/ 2;

    for (var i = 0; i < 7; i++) {
      final baseColor = (i + 1 == _dayOfWeek)
          ? PixelColors.weekActive
          : PixelColors.weekInactive;
      final color = Color.fromRGBO(
        (baseColor.r * 255).round(),
        (baseColor.g * 255).round(),
        (baseColor.b * 255).round(),
        baseColor.a * opacity,
      );
      _fillBlock(startX + i * step, y, scale, scale, color);
    }
  }

  void _stampScaled(
    PixelMatrix source,
    int originX,
    int originY,
    int scale,
    double opacity, {
    bool outline = false,
  }) {
    if (scale < 1 || opacity <= 0) return;
    final cells = <(int, int, Color)>[];
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final color = source.getPixel(x, y);
        if (color.toARGB32() == 0xFF000000 || color.a == 0) continue;
        final faded = opacity >= 1
            ? color
            : Color.fromRGBO(
                (color.r * 255).round(),
                (color.g * 255).round(),
                (color.b * 255).round(),
                color.a * opacity,
              );
        for (var dy = 0; dy < scale; dy++) {
          for (var dx = 0; dx < scale; dx++) {
            cells.add((
              originX + x * scale + dx,
              originY + y * scale + dy,
              faded,
            ));
          }
        }
      }
    }

    if (outline) {
      const black = Color(0xFF000000);
      for (final cell in cells) {
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            if (dx == 0 && dy == 0) continue;
            _matrix.setPixel(cell.$1 + dx, cell.$2 + dy, black);
          }
        }
      }
    }
    for (final cell in cells) {
      _matrix.setPixel(cell.$1, cell.$2, cell.$3);
    }
  }

  void _fillBlock(int x, int y, int width, int height, Color color) {
    for (var dy = 0; dy < height; dy++) {
      for (var dx = 0; dx < width; dx++) {
        _matrix.setPixel(x + dx, y + dy, color);
      }
    }
  }

  void _renderInfoText(
    String raw, {
    bool isError = false,
    bool isPlaceholder = false,
  }) {
    var text = PixelFont.sanitizeSmall(raw);
    final maxChars = _matrixWidth <= 0
        ? 1
        : ((_matrixWidth + PixelFont.charSpacing) /
                (PixelFont.charWidth + PixelFont.charSpacing))
            .floor()
            .clamp(1, 64);
    if (text.length > maxChars) {
      text = text.substring(0, maxChars);
    }

    final color = isError
        ? PixelColors.errorColor
        : isPlaceholder
            ? PixelColors.placeholderColor
            : PixelColors.infoColor;
    final textMatrix = PixelFont.renderSmallText(text, color);
    final fitted = ClockFacePlacement.largestScale(
      _matrixWidth,
      _matrixHeight,
      textMatrix.width,
      PixelFont.charHeight,
    );
    final scale = fitted == 0 ? 1 : fitted;
    final blockWidth = textMatrix.width * scale;
    final blockHeight = PixelFont.charHeight * scale;
    final startX = ((_matrixWidth - blockWidth) ~/ 2).clamp(0, _matrixWidth);
    final startY = ((_matrixHeight - blockHeight) ~/ 2).clamp(0, _matrixHeight);
    _stampScaled(textMatrix, startX, startY, scale, 1);
  }

  void _renderEffectWithClock(int deltaTime) {
    if (_pluginManager.isCombineMode) {
      _pluginManager.updateCombinedPlugins(_matrix, deltaTime);
    } else {
      _pluginManager.updateActivePlugin(_matrix, deltaTime);
    }
    _renderClockOverlay();
  }

  void _renderClockOverlay() {
    if (_modulesSynced && !_enabledModules.any((module) => module.type == ModuleType.dateTime)) {
      if (_enabledModules.isEmpty) return;
      final index = _currentModuleIndex.clamp(0, _enabledModules.length - 1);
      final module = _enabledModules[index];
      final render = _moduleRender[module.type];
      _renderOverlayText(render?.text ?? '---');
      return;
    }

    final timeMatrix = PixelFont.renderSmallText(_currentTime, PixelColors.timeColor);
    final placement = ClockFacePlacement.corner(
      matrixWidth: _matrixWidth,
      matrixHeight: _matrixHeight,
      smallWidth: timeMatrix.width,
    );
    _stampScaled(
      timeMatrix,
      placement.originX,
      placement.originY,
      placement.scale,
      1,
      outline: true,
    );
  }

  void _renderOverlayText(String raw) {
    final text = PixelFont.sanitizeSmall(raw);
    final textMatrix = PixelFont.renderSmallText(text, PixelColors.infoColor);
    final placement = ClockFacePlacement.corner(
      matrixWidth: _matrixWidth,
      matrixHeight: _matrixHeight,
      smallWidth: textMatrix.width,
    );
    _stampScaled(
      textMatrix,
      placement.originX,
      placement.originY,
      placement.scale,
      1,
      outline: true,
    );
  }

  void setDisplayMode(DisplayMode mode) {
    _displayState = _displayState.copyWith(mode: mode);
    if (mode != DisplayMode.effectWithClock) {
      _pluginManager.deactivatePlugin();
    }
    _restartTimer();
    notifyListeners();
  }

  void activatePlugin(String pluginId) {
    _pluginManager.activatePlugin(pluginId);
    _displayState = _displayState.copyWith(mode: DisplayMode.effectWithClock);
    _setTargetLayoutMode(ClockDisplayMode.miniTopLeft); // 触发缩小动画
    _restartTimer();
    notifyListeners();
  }

  void deactivatePlugin() {
    _pluginManager.deactivatePlugin();
    _pluginManager.setCombineMode(false);
    _displayState = _displayState.copyWith(mode: DisplayMode.clockOnly);
    _setTargetLayoutMode(ClockDisplayMode.centered); // 触发放大动画
    _restartTimer();
    notifyListeners();
  }

  void cycleNextEffect() {
    if (!_pluginManager.isPluginActive) {
      final plugins = _pluginManager.getAvailablePlugins();
      if (plugins.isNotEmpty) {
        activatePlugin(plugins.first.id);
      }
    } else {
      _pluginManager.cycleNextPlugin();
    }
    _displayState = _displayState.copyWith(mode: DisplayMode.effectWithClock);
    _setTargetLayoutMode(ClockDisplayMode.miniTopLeft);
    _restartTimer();
    notifyListeners();
  }

  void toggleEffect() {
    if (_pluginManager.isPluginActive) {
      deactivatePlugin();
    } else {
      cycleNextEffect();
    }
  }

  void _restartTimer() {
    _startClockUpdate();
  }

  // 组合模式
  bool get isCombineMode => _pluginManager.isCombineMode;
  Set<String> get combinedPluginIds => _pluginManager.activePluginIds;
  BlendMode get blendMode => _pluginManager.blendMode;

  void setCombineMode(bool enabled) {
    _pluginManager.setCombineMode(enabled);
    if (enabled) {
      _displayState = _displayState.copyWith(mode: DisplayMode.effectWithClock);
      _setTargetLayoutMode(ClockDisplayMode.miniTopLeft);
    }
    _restartTimer();
    notifyListeners();
  }

  void setBlendMode(BlendMode mode) {
    _pluginManager.setBlendMode(mode);
    notifyListeners();
  }

  void togglePluginInCombine(String pluginId) {
    _pluginManager.togglePluginInCombine(pluginId);
    if (_pluginManager.activePluginIds.isNotEmpty) {
      _displayState = _displayState.copyWith(mode: DisplayMode.effectWithClock);
      _setTargetLayoutMode(ClockDisplayMode.miniTopLeft);
    }
    _restartTimer();
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final appStateProvider = ChangeNotifierProvider((ref) => AppState());

class ModuleRenderData {
  final String text;
  final bool isError;
  final bool isPlaceholder;

  const ModuleRenderData({
    required this.text,
    this.isError = false,
    this.isPlaceholder = false,
  });
}
