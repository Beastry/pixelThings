import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class BilibiliData {
  final String uid;
  final String name;
  final int followers;
  final DateTime updatedAt;
  final bool isError;
  final String? errorMessage;

  const BilibiliData({
    required this.uid,
    this.name = '',
    this.followers = 0,
    required this.updatedAt,
    this.isError = false,
    this.errorMessage,
  });

  String get displayString {
    if (isError) return errorMessage ?? 'Error';
    return _formatNumber(followers);
  }

  String get followersString => _formatNumber(followers);

  static String _formatNumber(int num) {
    if (num >= 10000) {
      return '${(num / 10000).toStringAsFixed(1)}w';
    }
    return '$num';
  }

  static BilibiliData error(String message) {
    return BilibiliData(
      uid: '',
      updatedAt: DateTime.now(),
      isError: true,
      errorMessage: message,
    );
  }

  static BilibiliData placeholder() {
    return BilibiliData(
      uid: '',
      name: 'Not configured',
      followers: 0,
      updatedAt: DateTime.now(),
      isError: false,
      errorMessage: 'Enter UID',
    );
  }
}

class BilibiliService {
  static const String _uidPref = 'bilibili_uid';
  static const String _cachePref = 'bilibili_cache';
  static const String _cacheTimePref = 'bilibili_cache_time';
  static const Duration _cacheValidity = Duration(minutes: 15);

  String? _uid;
  BilibiliData? _cachedData;
  DateTime? _cacheTime;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _uid = prefs.getString(_uidPref);

    final cacheJson = prefs.getString(_cachePref);
    final cacheTimeMs = prefs.getInt(_cacheTimePref);

    if (cacheJson != null && cacheTimeMs != null) {
      try {
        final json = jsonDecode(cacheJson);
        _cachedData = BilibiliData(
          uid: json['uid'] ?? '',
          name: json['name'] ?? '',
          followers: json['followers'] ?? 0,
          updatedAt: DateTime.fromMillisecondsSinceEpoch(json['updatedAt'] ?? 0),
        );
        _cacheTime = DateTime.fromMillisecondsSinceEpoch(cacheTimeMs);
      } catch (e) {
        debugPrint('Failed to load Bilibili cache: $e');
      }
    }
  }

  Future<void> setUid(String uid) async {
    _uid = uid;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_uidPref, uid);
    _cachedData = null;
    _cacheTime = null;
  }

  String? get uid => _uid;
  bool get hasUid => _uid != null && _uid!.isNotEmpty;

  Future<BilibiliData> getData({bool forceRefresh = false}) async {
    if (!hasUid) {
      return BilibiliData.placeholder();
    }

    if (!forceRefresh && _cachedData != null && _cacheTime != null) {
      final now = DateTime.now();
      if (now.difference(_cacheTime!) < _cacheValidity) {
        return _cachedData!;
      }
    }

    try {
      final url = Uri.parse(
        'https://api.bilibili.com/x/relation/stat?vmid=$_uid',
      );
      final response = await http.get(url, headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
        'Referer': 'https://space.bilibili.com/',
      }).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['code'] == 0 && json['data'] != null) {
          final followers = json['data']['follower'] ?? 0;

          String name = '';
          try {
            final infoUrl = Uri.parse(
              'https://api.bilibili.com/x/space/wbi/acc/info?mid=$_uid',
            );
            final infoResponse = await http.get(infoUrl, headers: {
              'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
              'Referer': 'https://space.bilibili.com/',
            }).timeout(const Duration(seconds: 10));
            
            if (infoResponse.statusCode == 200) {
              final infoJson = jsonDecode(infoResponse.body);
              if (infoJson['code'] == 0 && infoJson['data'] != null) {
                name = infoJson['data']['name'] ?? '';
              }
            }
          } catch (e) {
            debugPrint('Failed to fetch Bilibili name: $e');
          }

          _cachedData = BilibiliData(
            uid: _uid!,
            name: name,
            followers: followers,
            updatedAt: DateTime.now(),
          );
          _cacheTime = DateTime.now();

          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_cachePref, jsonEncode({
            'uid': _uid,
            'name': name,
            'followers': followers,
            'updatedAt': _cacheTime!.millisecondsSinceEpoch,
          }));
          await prefs.setInt(_cacheTimePref, _cacheTime!.millisecondsSinceEpoch);

          return _cachedData!;
        } else {
          return _cachedData ?? BilibiliData.error('Invalid response');
        }
      } else {
        return _cachedData ?? BilibiliData.error('API error');
      }
    } catch (e) {
      debugPrint('Bilibili fetch error: $e');
      return _cachedData ?? BilibiliData.error('Network error');
    }
  }

  BilibiliData? get cachedData => _cachedData;
}
