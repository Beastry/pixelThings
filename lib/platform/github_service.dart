import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class GitHubData {
  final String username;
  final int followers;
  final int publicRepos;
  final int totalStars;
  final DateTime updatedAt;
  final bool isError;
  final String? errorMessage;

  const GitHubData({
    required this.username,
    this.followers = 0,
    this.publicRepos = 0,
    this.totalStars = 0,
    required this.updatedAt,
    this.isError = false,
    this.errorMessage,
  });

  String get displayString {
    if (isError) return errorMessage ?? 'Error';
    return '$followers';
  }

  String get followersString => '$followers';
  String get starsString => '$totalStars';

  static GitHubData error(String message) {
    return GitHubData(
      username: '',
      updatedAt: DateTime.now(),
      isError: true,
      errorMessage: message,
    );
  }

  static GitHubData placeholder() {
    return GitHubData(
      username: 'demo',
      followers: 0,
      publicRepos: 0,
      totalStars: 0,
      updatedAt: DateTime.now(),
      isError: false,
      errorMessage: 'Not configured',
    );
  }
}

class GitHubService {
  static const String _usernamePref = 'github_username';
  static const String _cachePref = 'github_cache';
  static const String _cacheTimePref = 'github_cache_time';
  static const Duration _cacheValidity = Duration(minutes: 15);

  String? _username;
  GitHubData? _cachedData;
  DateTime? _cacheTime;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _username = prefs.getString(_usernamePref);

    final cacheJson = prefs.getString(_cachePref);
    final cacheTimeMs = prefs.getInt(_cacheTimePref);

    if (cacheJson != null && cacheTimeMs != null) {
      try {
        final json = jsonDecode(cacheJson);
        _cachedData = GitHubData(
          username: json['username'] ?? '',
          followers: json['followers'] ?? 0,
          publicRepos: json['publicRepos'] ?? 0,
          totalStars: json['totalStars'] ?? 0,
          updatedAt: DateTime.fromMillisecondsSinceEpoch(json['updatedAt'] ?? 0),
        );
        _cacheTime = DateTime.fromMillisecondsSinceEpoch(cacheTimeMs);
      } catch (e) {
        debugPrint('Failed to load GitHub cache: $e');
      }
    }
  }

  Future<void> setUsername(String username) async {
    _username = username;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usernamePref, username);
    _cachedData = null;
    _cacheTime = null;
  }

  String? get username => _username;
  bool get hasUsername => _username != null && _username!.isNotEmpty;

  Future<GitHubData> getData({bool forceRefresh = false}) async {
    if (!hasUsername) {
      return GitHubData.placeholder();
    }

    if (!forceRefresh && _cachedData != null && _cacheTime != null) {
      final now = DateTime.now();
      if (now.difference(_cacheTime!) < _cacheValidity) {
        return _cachedData!;
      }
    }

    try {
      final userUrl = Uri.parse('https://api.github.com/users/$_username');
      final userResponse = await http.get(
        userUrl,
        headers: {'Accept': 'application/vnd.github.v3+json'},
      ).timeout(const Duration(seconds: 10));

      if (userResponse.statusCode == 200) {
        final userJson = jsonDecode(userResponse.body);
        final followers = userJson['followers'] ?? 0;
        final publicRepos = userJson['public_repos'] ?? 0;

        int totalStars = 0;
        try {
          final reposUrl = Uri.parse(
            'https://api.github.com/users/$_username/repos?per_page=100',
          );
          final reposResponse = await http.get(
            reposUrl,
            headers: {'Accept': 'application/vnd.github.v3+json'},
          ).timeout(const Duration(seconds: 10));

          if (reposResponse.statusCode == 200) {
            final repos = jsonDecode(reposResponse.body) as List;
            for (final repo in repos) {
              totalStars += (repo['stargazers_count'] ?? 0) as int;
            }
          }
        } catch (e) {
          debugPrint('Failed to fetch GitHub stars: $e');
        }

        _cachedData = GitHubData(
          username: _username!,
          followers: followers,
          publicRepos: publicRepos,
          totalStars: totalStars,
          updatedAt: DateTime.now(),
        );
        _cacheTime = DateTime.now();

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cachePref, jsonEncode({
          'username': _username,
          'followers': followers,
          'publicRepos': publicRepos,
          'totalStars': totalStars,
          'updatedAt': _cacheTime!.millisecondsSinceEpoch,
        }));
        await prefs.setInt(_cacheTimePref, _cacheTime!.millisecondsSinceEpoch);

        return _cachedData!;
      } else if (userResponse.statusCode == 404) {
        return GitHubData.error('User not found');
      } else {
        return _cachedData ?? GitHubData.error('API error');
      }
    } catch (e) {
      debugPrint('GitHub fetch error: $e');
      return _cachedData ?? GitHubData.error('Network error');
    }
  }

  GitHubData? get cachedData => _cachedData;
}
