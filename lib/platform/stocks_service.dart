import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class StockData {
  final String symbol;
  final String name;
  final double price;
  final double change;
  final double changePercent;
  final DateTime updatedAt;
  final bool isError;
  final String? errorMessage;

  const StockData({
    required this.symbol,
    this.name = '',
    this.price = 0,
    this.change = 0,
    this.changePercent = 0,
    required this.updatedAt,
    this.isError = false,
    this.errorMessage,
  });

  String get displayString {
    if (isError) return errorMessage ?? 'Error';
    final sign = change >= 0 ? '+' : '';
    return '$sign${changePercent.toStringAsFixed(2)}%';
  }

  String get priceString => price.toStringAsFixed(2);

  String get changeString {
    final sign = change >= 0 ? '+' : '';
    return '$sign${change.toStringAsFixed(2)}';
  }

  bool get isUp => change >= 0;

  static StockData error(String message) {
    return StockData(
      symbol: '',
      updatedAt: DateTime.now(),
      isError: true,
      errorMessage: message,
    );
  }

  static StockData placeholder() {
    return StockData(
      symbol: '',
      name: 'Not configured',
      price: 0,
      change: 0,
      changePercent: 0,
      updatedAt: DateTime.now(),
      isError: false,
      errorMessage: 'Enter symbol',
    );
  }

  static StockData demo() {
    return StockData(
      symbol: 'DEMO',
      name: 'Demo Stock',
      price: 100.00,
      change: 2.50,
      changePercent: 2.56,
      updatedAt: DateTime.now(),
    );
  }
}

class StocksService {
  static const String _symbolPref = 'stock_symbol';
  static const String _apiKeyPref = 'stock_api_key';
  static const String _cachePref = 'stock_cache';
  static const String _cacheTimePref = 'stock_cache_time';
  static const Duration _cacheValidity = Duration(minutes: 5);

  String? _symbol;
  String? _apiKey;
  StockData? _cachedData;
  DateTime? _cacheTime;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _symbol = prefs.getString(_symbolPref);
    _apiKey = prefs.getString(_apiKeyPref);

    final cacheJson = prefs.getString(_cachePref);
    final cacheTimeMs = prefs.getInt(_cacheTimePref);

    if (cacheJson != null && cacheTimeMs != null) {
      try {
        final json = jsonDecode(cacheJson);
        _cachedData = StockData(
          symbol: json['symbol'] ?? '',
          name: json['name'] ?? '',
          price: (json['price'] ?? 0).toDouble(),
          change: (json['change'] ?? 0).toDouble(),
          changePercent: (json['changePercent'] ?? 0).toDouble(),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(json['updatedAt'] ?? 0),
        );
        _cacheTime = DateTime.fromMillisecondsSinceEpoch(cacheTimeMs);
      } catch (e) {
        debugPrint('Failed to load stock cache: $e');
      }
    }
  }

  Future<void> setSymbol(String symbol) async {
    _symbol = symbol.toUpperCase();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_symbolPref, _symbol!);
    _cachedData = null;
    _cacheTime = null;
  }

  Future<void> setApiKey(String apiKey) async {
    _apiKey = apiKey;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeyPref, apiKey);
  }

  String? get symbol => _symbol;
  bool get hasSymbol => _symbol != null && _symbol!.isNotEmpty;
  bool get hasApiKey => _apiKey != null && _apiKey!.isNotEmpty;

  Future<StockData> getData({bool forceRefresh = false}) async {
    if (!hasSymbol) {
      return StockData.placeholder();
    }

    if (!hasApiKey) {
      return StockData.demo();
    }

    if (!forceRefresh && _cachedData != null && _cacheTime != null) {
      final now = DateTime.now();
      if (now.difference(_cacheTime!) < _cacheValidity) {
        return _cachedData!;
      }
    }

    try {
      final url = Uri.parse(
        'https://www.alphavantage.co/query'
        '?function=GLOBAL_QUOTE'
        '&symbol=$_symbol'
        '&apikey=$_apiKey',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final quote = json['Global Quote'];

        if (quote != null && quote['05. price'] != null) {
          final price = double.tryParse(quote['05. price'] ?? '0') ?? 0;
          final change = double.tryParse(quote['09. change'] ?? '0') ?? 0;
          final changePercent = double.tryParse(
            (quote['10. change percent'] ?? '0').toString().replaceAll('%', ''),
          ) ?? 0;

          _cachedData = StockData(
            symbol: _symbol!,
            name: _symbol!,
            price: price,
            change: change,
            changePercent: changePercent,
            updatedAt: DateTime.now(),
          );
          _cacheTime = DateTime.now();

          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_cachePref, jsonEncode({
            'symbol': _symbol,
            'name': _symbol,
            'price': price,
            'change': change,
            'changePercent': changePercent,
            'updatedAt': _cacheTime!.millisecondsSinceEpoch,
          }));
          await prefs.setInt(_cacheTimePref, _cacheTime!.millisecondsSinceEpoch);

          return _cachedData!;
        } else if (json['Note'] != null) {
          return _cachedData ?? StockData.error('Rate limited');
        } else {
          return _cachedData ?? StockData.error('No data');
        }
      } else {
        return _cachedData ?? StockData.error('API error');
      }
    } catch (e) {
      debugPrint('Stock fetch error: $e');
      return _cachedData ?? StockData.error('Network error');
    }
  }

  StockData? get cachedData => _cachedData;
}
