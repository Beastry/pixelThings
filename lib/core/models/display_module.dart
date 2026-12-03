enum ModuleType {
  dateTime,
  weather,
  bilibili,
  github,
  stocks,
  customText,
  battery,
  countdown,
}

extension ModuleTypeExtension on ModuleType {
  String get displayName {
    switch (this) {
      case ModuleType.dateTime:
        return 'Date/Time';
      case ModuleType.weather:
        return 'Weather';
      case ModuleType.bilibili:
        return 'Bilibili';
      case ModuleType.github:
        return 'GitHub';
      case ModuleType.stocks:
        return 'Stocks';
      case ModuleType.customText:
        return 'Custom Text';
      case ModuleType.battery:
        return 'Battery';
      case ModuleType.countdown:
        return 'Countdown';
    }
  }

  String get description {
    switch (this) {
      case ModuleType.dateTime:
        return 'Shows current date and time';
      case ModuleType.weather:
        return 'Shows weather temperature';
      case ModuleType.bilibili:
        return 'Shows Bilibili follower count';
      case ModuleType.github:
        return 'Shows GitHub followers/stars';
      case ModuleType.stocks:
        return 'Shows stock price changes';
      case ModuleType.customText:
        return 'Shows custom text';
      case ModuleType.battery:
        return 'Shows battery level';
      case ModuleType.countdown:
        return 'Shows countdown to date';
    }
  }

  bool get requiresConfiguration {
    switch (this) {
      case ModuleType.weather:
      case ModuleType.bilibili:
      case ModuleType.github:
      case ModuleType.stocks:
      case ModuleType.customText:
      case ModuleType.countdown:
        return true;
      case ModuleType.dateTime:
      case ModuleType.battery:
        return false;
    }
  }

  int get defaultOrder {
    switch (this) {
      case ModuleType.dateTime:
        return 0;
      case ModuleType.weather:
        return 1;
      case ModuleType.battery:
        return 2;
      case ModuleType.countdown:
        return 3;
      case ModuleType.customText:
        return 4;
      case ModuleType.bilibili:
        return 5;
      case ModuleType.github:
        return 6;
      case ModuleType.stocks:
        return 7;
    }
  }
}

class ModuleConfig {
  final String? apiKey;
  final String? userId;
  final String? username;
  final String? stockSymbol;
  final String? customText;
  final String? city;
  final DateTime? targetDate;
  final String? targetLabel;

  const ModuleConfig({
    this.apiKey,
    this.userId,
    this.username,
    this.stockSymbol,
    this.customText,
    this.city,
    this.targetDate,
    this.targetLabel,
  });

  ModuleConfig copyWith({
    String? apiKey,
    String? userId,
    String? username,
    String? stockSymbol,
    String? customText,
    String? city,
    DateTime? targetDate,
    String? targetLabel,
  }) {
    return ModuleConfig(
      apiKey: apiKey ?? this.apiKey,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      stockSymbol: stockSymbol ?? this.stockSymbol,
      customText: customText ?? this.customText,
      city: city ?? this.city,
      targetDate: targetDate ?? this.targetDate,
      targetLabel: targetLabel ?? this.targetLabel,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'apiKey': apiKey,
      'userId': userId,
      'username': username,
      'stockSymbol': stockSymbol,
      'customText': customText,
      'city': city,
      'targetDate': targetDate?.millisecondsSinceEpoch,
      'targetLabel': targetLabel,
    };
  }

  factory ModuleConfig.fromJson(Map<String, dynamic> json) {
    return ModuleConfig(
      apiKey: json['apiKey'],
      userId: json['userId'],
      username: json['username'],
      stockSymbol: json['stockSymbol'],
      customText: json['customText'],
      city: json['city'],
      targetDate: json['targetDate'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['targetDate'])
          : null,
      targetLabel: json['targetLabel'],
    );
  }
}

class ModuleState {
  final ModuleType type;
  final bool enabled;
  final int order;
  final ModuleConfig config;

  const ModuleState({
    required this.type,
    this.enabled = false,
    required this.order,
    this.config = const ModuleConfig(),
  });

  ModuleState copyWith({
    ModuleType? type,
    bool? enabled,
    int? order,
    ModuleConfig? config,
  }) {
    return ModuleState(
      type: type ?? this.type,
      enabled: enabled ?? this.enabled,
      order: order ?? this.order,
      config: config ?? this.config,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.index,
      'enabled': enabled,
      'order': order,
      'config': config.toJson(),
    };
  }

  factory ModuleState.fromJson(Map<String, dynamic> json) {
    return ModuleState(
      type: ModuleType.values[json['type'] ?? 0],
      enabled: json['enabled'] ?? false,
      order: json['order'] ?? 0,
      config: json['config'] != null
          ? ModuleConfig.fromJson(json['config'])
          : const ModuleConfig(),
    );
  }

  static ModuleState defaultFor(ModuleType type) {
    return ModuleState(
      type: type,
      enabled: type == ModuleType.dateTime,
      order: type.defaultOrder,
    );
  }
}

class ModuleSettings {
  final List<ModuleState> modules;

  /// Bumped when fetched display text changes. Not persisted.
  final int dataEpoch;

  const ModuleSettings({this.modules = const [], this.dataEpoch = 0});

  ModuleSettings copyWith({List<ModuleState>? modules, int? dataEpoch}) {
    return ModuleSettings(
      modules: modules ?? this.modules,
      dataEpoch: dataEpoch ?? this.dataEpoch,
    );
  }

  ModuleSettings withModules(List<ModuleState> modules) {
    return ModuleSettings(modules: modules, dataEpoch: dataEpoch);
  }

  List<ModuleState> get enabledModules {
    return modules.where((m) => m.enabled).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
  }

  ModuleState? getModule(ModuleType type) {
    try {
      return modules.firstWhere((m) => m.type == type);
    } catch (e) {
      return null;
    }
  }

  ModuleSettings updateModule(ModuleState updated) {
    final newModules = modules.map((m) {
      if (m.type == updated.type) return updated;
      return m;
    }).toList();
    return withModules(newModules);
  }

  ModuleSettings toggleModule(ModuleType type) {
    final newModules = modules.map((m) {
      if (m.type == type) {
        return m.copyWith(enabled: !m.enabled);
      }
      return m;
    }).toList();
    return withModules(newModules);
  }

  ModuleSettings reorderModule(ModuleType type, int newOrder) {
    final module = getModule(type);
    if (module == null) return this;

    final oldOrder = module.order;
    if (oldOrder == newOrder) return this;

    final newModules = modules.map((m) {
      if (m.type == type) {
        return m.copyWith(order: newOrder);
      }
      if (oldOrder < newOrder) {
        if (m.order > oldOrder && m.order <= newOrder) {
          return m.copyWith(order: m.order - 1);
        }
      } else {
        if (m.order >= newOrder && m.order < oldOrder) {
          return m.copyWith(order: m.order + 1);
        }
      }
      return m;
    }).toList();

    return withModules(newModules);
  }

  /// Keeps saved order and enabled flags. Modules missing from an older
  /// save are appended after the highest saved order, disabled, so turning
  /// one on later uses that default position. Re-enabling a module that was
  /// only toggled off keeps the order the user already arranged.
  ModuleSettings ensureAllTypes() {
    if (modules.isEmpty) {
      return ModuleSettings(
        modules: ModuleType.values.map(ModuleState.defaultFor).toList(),
        dataEpoch: dataEpoch,
      );
    }

    final byType = {for (final module in modules) module.type: module};
    var nextOrder = modules.map((m) => m.order).reduce((a, b) => a > b ? a : b) + 1;
    final merged = <ModuleState>[];
    for (final type in ModuleType.values) {
      final existing = byType[type];
      if (existing != null) {
        merged.add(existing);
      } else {
        merged.add(ModuleState(
          type: type,
          enabled: false,
          order: nextOrder,
        ));
        nextOrder += 1;
      }
    }
    return withModules(merged);
  }

  Map<String, dynamic> toJson() {
    return {
      'modules': modules.map((m) => m.toJson()).toList(),
    };
  }

  factory ModuleSettings.fromJson(Map<String, dynamic> json) {
    final modulesList = json['modules'] as List<dynamic>? ?? [];
    return ModuleSettings(
      modules: modulesList.map((m) => ModuleState.fromJson(m)).toList(),
    ).ensureAllTypes();
  }

  static ModuleSettings defaultSettings() {
    return ModuleSettings(
      modules: ModuleType.values.map((t) => ModuleState.defaultFor(t)).toList(),
    );
  }
}
