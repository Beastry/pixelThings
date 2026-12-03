import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pixel_things/core/models/display_module.dart';
import 'package:pixel_things/platform/weather_service.dart';
import 'package:pixel_things/platform/github_service.dart';
import 'package:pixel_things/platform/bilibili_service.dart';
import 'package:pixel_things/platform/stocks_service.dart';
import 'package:pixel_things/platform/battery_service.dart';
import 'package:pixel_things/providers/timer_provider.dart';
import 'package:pixel_things/core/models/timer_models.dart';

class ModuleData {
  final ModuleType type;
  final String displayText;
  final bool isError;
  final bool isPlaceholder;
  final String? errorMessage;

  const ModuleData({
    required this.type,
    required this.displayText,
    this.isError = false,
    this.isPlaceholder = false,
    this.errorMessage,
  });

  static ModuleData loading(ModuleType type) {
    return ModuleData(
      type: type,
      displayText: '---',
      isPlaceholder: true,
    );
  }

  static ModuleData error(ModuleType type, String message) {
    return ModuleData(
      type: type,
      displayText: shortError(message),
      isError: true,
      errorMessage: message,
    );
  }

  static String shortError(String? message) {
    final text = (message ?? '').toLowerCase();
    if (text.contains('network') || text.contains('timeout')) return 'NO NET';
    if (text.contains('not found') || text.contains('user')) return 'NO USER';
    if (text.contains('rate') || text.contains('limit')) return 'LIMIT';
    if (text.contains('symbol')) return 'NO SYM';
    if (text.isEmpty) return 'ERR';
    return 'ERR';
  }
}

class ModuleNotifier extends StateNotifier<ModuleSettings> {
  static const String _storageKey = 'module_settings';

  final Ref _ref;
  final WeatherService _weatherService = WeatherService();
  final GitHubService _githubService = GitHubService();
  final BilibiliService _bilibiliService = BilibiliService();
  final StocksService _stocksService = StocksService();

  Timer? _refreshTimer;
  StreamSubscription<BatteryInfo>? _batterySub;
  final Map<ModuleType, ModuleData> _moduleDataCache = {};

  Map<ModuleType, ModuleData> get cachedData => _moduleDataCache;

  ModuleNotifier(this._ref) : super(ModuleSettings.defaultSettings()) {
    _ref.listen(countdownProvider, (_, __) {
      _refreshModule(ModuleType.countdown);
    });
    _init();
  }

  Future<void> _init() async {
    await _loadSettings();
    await _initServices();
    _startRefreshTimer();
    await refreshAllModules();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_storageKey);
      if (jsonString != null) {
        final json = jsonDecode(jsonString);
        state = ModuleSettings.fromJson(json).ensureAllTypes();
      }
    } catch (e) {
      debugPrint('Failed to load module settings: $e');
      state = ModuleSettings.defaultSettings();
    }

    if (state.modules.length != ModuleType.values.length) {
      state = state.ensureAllTypes();
      await _saveSettings();
    }
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(state.toJson()));
    } catch (e) {
      debugPrint('Failed to save module settings: $e');
    }
  }

  Future<void> _initServices() async {
    await _weatherService.init();
    await _githubService.init();
    await _bilibiliService.init();
    await _stocksService.init();
    await BatteryService.instance.initialize();
    _batterySub = BatteryService.instance.onBatteryChanged.listen((_) {
      _refreshModule(ModuleType.battery);
    });
  }

  void _startRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => refreshAllModules(),
    );
  }

  Future<void> refreshAllModules() async {
    for (final module in state.enabledModules) {
      await _refreshModule(module.type);
    }
  }

  Future<void> _refreshModule(ModuleType type) async {
    final module = state.getModule(type);
    if (module == null || !module.enabled) return;

    ModuleData data;

    switch (type) {
      case ModuleType.dateTime:
        data = ModuleData(type: type, displayText: '');
        break;

      case ModuleType.weather:
        if (!_weatherService.hasApiKey) {
          data = const ModuleData(
            type: ModuleType.weather,
            displayText: 'DEMO 22°',
            isPlaceholder: true,
            errorMessage: 'Add an OpenWeatherMap API key for live weather',
          );
        } else {
          final weather = await _weatherService.getWeather();
          if (weather == null || weather.location == 'Demo City') {
            data = const ModuleData(
              type: ModuleType.weather,
              displayText: 'NO WX',
              isError: true,
              errorMessage: 'Weather fetch failed',
            );
          } else {
            data = ModuleData(
              type: type,
              displayText: weather.temperatureString,
            );
          }
        }
        break;

      case ModuleType.bilibili:
        final bilibili = await _bilibiliService.getData();
        if (! _bilibiliService.hasUid || bilibili.errorMessage == 'Enter UID') {
          data = const ModuleData(
            type: ModuleType.bilibili,
            displayText: 'SET UID',
            isPlaceholder: true,
            errorMessage: 'Enter a Bilibili UID',
          );
        } else if (bilibili.isError) {
          data = ModuleData.error(type, bilibili.errorMessage ?? 'Error');
        } else {
          data = ModuleData(
            type: type,
            displayText: 'B ${bilibili.followersString}',
          );
        }
        break;

      case ModuleType.github:
        final github = await _githubService.getData();
        if (!_githubService.hasUsername || github.errorMessage == 'Not configured') {
          data = const ModuleData(
            type: ModuleType.github,
            displayText: 'SET USER',
            isPlaceholder: true,
            errorMessage: 'Enter a GitHub username',
          );
        } else if (github.isError) {
          data = ModuleData.error(type, github.errorMessage ?? 'Error');
        } else {
          data = ModuleData(
            type: type,
            displayText: 'GH ${github.followersString}',
          );
        }
        break;

      case ModuleType.stocks:
        if (!_stocksService.hasSymbol) {
          data = const ModuleData(
            type: ModuleType.stocks,
            displayText: 'SET SYM',
            isPlaceholder: true,
            errorMessage: 'Enter a stock symbol',
          );
        } else if (!_stocksService.hasApiKey) {
          data = const ModuleData(
            type: ModuleType.stocks,
            displayText: 'DEMO +2.6',
            isPlaceholder: true,
            errorMessage: 'Add an Alpha Vantage API key for a live quote',
          );
        } else {
          final stock = await _stocksService.getData();
          if (stock.isError || stock.symbol == 'DEMO') {
            data = ModuleData.error(type, stock.errorMessage ?? 'No data');
          } else {
            final sign = stock.isUp ? '+' : '';
            data = ModuleData(
              type: type,
              displayText: '${stock.symbol} $sign${stock.changePercent.toStringAsFixed(1)}',
            );
          }
        }
        break;

      case ModuleType.customText:
        final config = module.config;
        final text = config.customText ?? '';
        if (text.trim().isEmpty) {
          data = const ModuleData(
            type: ModuleType.customText,
            displayText: 'SET TXT',
            isPlaceholder: true,
          );
        } else {
          data = ModuleData(type: type, displayText: text);
        }
        break;

      case ModuleType.battery:
        final battery = BatteryService.instance.currentInfo;
        if (battery.isAvailable) {
          final statusIcon = battery.status == BatteryStatus.charging ? '+' : '';
          data = ModuleData(
            type: type,
            displayText: '${battery.level}%$statusIcon',
          );
        } else {
          data = const ModuleData(
            type: ModuleType.battery,
            displayText: 'NO BAT',
            isPlaceholder: true,
            errorMessage: 'Battery is unavailable on this device',
          );
        }
        break;

      case ModuleType.countdown:
        final active = _soonestCountdown();
        if (active != null) {
          data = ModuleData(
            type: type,
            displayText: _formatRemaining(active.remaining, active.name),
          );
        } else {
          final targetDate = module.config.targetDate;
          if (targetDate != null) {
            data = ModuleData(
              type: type,
              displayText: _formatRemaining(
                targetDate.difference(DateTime.now()),
                module.config.targetLabel,
              ),
            );
          } else {
            data = const ModuleData(
              type: ModuleType.countdown,
              displayText: 'SET CD',
              isPlaceholder: true,
              errorMessage: 'Add a countdown in Tools or set a target date',
            );
          }
        }
        break;
    }

    if (state.getModule(type)?.enabled != true) return;
    final previous = _moduleDataCache[type];
    _moduleDataCache[type] = data;
    if (previous?.displayText == data.displayText &&
        previous?.isError == data.isError &&
        previous?.isPlaceholder == data.isPlaceholder) {
      return;
    }
    state = state.copyWith(dataEpoch: state.dataEpoch + 1);
  }

  CountdownTimer? _soonestCountdown() {
    final timers = _ref.read(countdownProvider);
    final active = timers.where((timer) => timer.isActive && !timer.isExpired).toList();
    if (active.isEmpty) return null;
    active.sort((a, b) => a.remaining.compareTo(b.remaining));
    return active.first;
  }

  String _formatRemaining(Duration remaining, String? label) {
    if (remaining <= Duration.zero) return 'DONE';
    final days = remaining.inDays;
    final hours = remaining.inHours.remainder(24);
    final mins = remaining.inMinutes.remainder(60);
    final core = days > 0
        ? '${days}D ${hours}H'
        : '${hours.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}';
    final prefix = _shortLabel(label);
    return prefix.isEmpty ? core : '$prefix $core';
  }

  String _shortLabel(String? label) {
    if (label == null || label.isEmpty) return '';
    final buffer = StringBuffer();
    for (final char in label.toUpperCase().split('')) {
      final code = char.codeUnitAt(0);
      final isDigit = code >= 48 && code <= 57;
      final isLetter = code >= 65 && code <= 90;
      if (isDigit || isLetter) buffer.write(char);
      if (buffer.length >= 4) break;
    }
    return buffer.toString();
  }

  Future<void> toggleModule(ModuleType type) async {
    state = state.toggleModule(type);
    await _saveSettings();

    final module = state.getModule(type);
    if (module != null && module.enabled) {
      await _refreshModule(type);
    }
  }

  Future<void> moveModuleUp(ModuleType type) async {
    final module = state.getModule(type);
    if (module == null) return;
    final minOrder = state.modules.map((m) => m.order).reduce((a, b) => a < b ? a : b);
    if (module.order <= minOrder) return;

    state = state.reorderModule(type, module.order - 1);
    await _saveSettings();
  }

  Future<void> moveModuleDown(ModuleType type) async {
    final module = state.getModule(type);
    if (module == null) return;
    final maxOrder = state.modules.map((m) => m.order).reduce((a, b) => a > b ? a : b);
    if (module.order >= maxOrder) return;

    state = state.reorderModule(type, module.order + 1);
    await _saveSettings();
  }

  Future<void> moveModuleTo(ModuleType type, int newIndex) async {
    final sorted = [...state.modules]..sort((a, b) => a.order.compareTo(b.order));
    final currentIndex = sorted.indexWhere((module) => module.type == type);
    if (currentIndex < 0 || newIndex < 0 || newIndex >= sorted.length || currentIndex == newIndex) {
      return;
    }

    final moving = sorted.removeAt(currentIndex);
    sorted.insert(newIndex, moving);
    state = state.withModules([
      for (var i = 0; i < sorted.length; i++) sorted[i].copyWith(order: i),
    ]);
    await _saveSettings();
  }

  Future<void> updateModuleConfig(ModuleType type, ModuleConfig config) async {
    final module = state.getModule(type);
    if (module == null) return;

    state = state.updateModule(module.copyWith(config: config));
    await _saveSettings();

    switch (type) {
      case ModuleType.weather:
        if (config.city != null) {
          await _weatherService.setCity(config.city!);
        }
        if (config.apiKey != null) {
          await _weatherService.setApiKey(config.apiKey!);
        }
        break;
      case ModuleType.github:
        if (config.username != null) {
          await _githubService.setUsername(config.username!);
        }
        break;
      case ModuleType.bilibili:
        if (config.userId != null) {
          await _bilibiliService.setUid(config.userId!);
        }
        break;
      case ModuleType.stocks:
        if (config.stockSymbol != null) {
          await _stocksService.setSymbol(config.stockSymbol!);
        }
        if (config.apiKey != null) {
          await _stocksService.setApiKey(config.apiKey!);
        }
        break;
      default:
        break;
    }

    if (module.enabled) {
      await _refreshModule(type);
    }
  }

  WeatherService get weatherService => _weatherService;
  GitHubService get githubService => _githubService;
  BilibiliService get bilibiliService => _bilibiliService;
  StocksService get stocksService => _stocksService;

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _batterySub?.cancel();
    super.dispose();
  }
}

final moduleProvider = StateNotifierProvider<ModuleNotifier, ModuleSettings>((ref) {
  return ModuleNotifier(ref);
});
