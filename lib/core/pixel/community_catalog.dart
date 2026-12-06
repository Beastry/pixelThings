import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';

/// Catalog rows use the studio palette and the import screen's grid maximums
/// (width 1..64, height 1..32). One lowercase hex digit is one palette index.
/// Keep this aligned with cloudflare/community/src/validate.ts.
const int communityMaxWidth = 64;
const int communityMaxHeight = 32;

const String _seedAsset = 'cloudflare/community/seed/works.json';

final RegExp _idPattern = RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$');
final RegExp _labelPattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9 ]*$');
final RegExp _pixelsPattern = RegExp(r'^[0-9a-f]+$');

/// Empty unless the app is started with
/// `--dart-define=COMMUNITY_CATALOG_URL=...`.
/// No production hostname is built into the app.
class CommunityCatalogConfig {
  static const String baseUrl = String.fromEnvironment('COMMUNITY_CATALOG_URL');
}

enum CommunityCatalogOrigin { bundledSeed, remote, remoteFellBackToSeed }

class CommunityWork {
  final String id;
  final String title;
  final String authorLabel;
  final int width;
  final int height;
  final String pixels;

  const CommunityWork({
    required this.id,
    required this.title,
    required this.authorLabel,
    required this.width,
    required this.height,
    required this.pixels,
  });

  String? get validationError => communityWorkError(this);

  List<Color>? get previewColors {
    if (validationError != null) return null;
    return [
      for (final unit in pixels.codeUnits)
        PixelPalette.fullPalette[int.parse(String.fromCharCode(unit), radix: 16)],
    ];
  }

  /// Null when the row breaks the palette or grid. Otherwise a library piece
  /// whose pixels are palette colors and whose size is the catalog grid.
  SavedPixelArt? toSavedPixelArt() {
    if (validationError != null) return null;
    return decodePixelArt('PX1:${width}x$height:$pixels', title: title);
  }

  static CommunityWork? tryParse(Object? input) {
    if (input is! Map) return null;
    return CommunityWork(
      id: input['id'] is String ? input['id'] as String : '',
      title: input['title'] is String ? input['title'] as String : '',
      authorLabel: input['authorLabel'] is String ? input['authorLabel'] as String : '',
      width: input['width'] is int ? input['width'] as int : 0,
      height: input['height'] is int ? input['height'] as int : 0,
      pixels: input['pixels'] is String ? input['pixels'] as String : '',
    );
  }
}

class ParsedCommunityCatalog {
  final List<CommunityWork> works;
  final int skipped;

  const ParsedCommunityCatalog({required this.works, required this.skipped});
}

class CommunityCatalogSnapshot {
  final List<CommunityWork> works;
  final CommunityCatalogOrigin origin;
  final String note;

  const CommunityCatalogSnapshot({
    required this.works,
    required this.origin,
    required this.note,
  });
}

String? communityWorkError(CommunityWork work) {
  if (work.id.isEmpty || work.id.length > 64 || !_idPattern.hasMatch(work.id)) {
    return 'id';
  }
  if (!_isLabel(work.title, 40)) return 'title';
  if (!_isLabel(work.authorLabel, 24)) return 'authorLabel';
  if (work.width < 1 || work.width > communityMaxWidth) return 'width';
  if (work.height < 1 || work.height > communityMaxHeight) return 'height';
  if (work.pixels.length != work.width * work.height) return 'pixels';
  if (!_pixelsPattern.hasMatch(work.pixels)) return 'pixels';
  return null;
}

bool _isLabel(String value, int maxLength) {
  return value.length <= maxLength && _labelPattern.hasMatch(value);
}

String normalizeCommunityCatalogBaseUrl(String raw) {
  var text = raw.trim();
  while (text.endsWith('/')) {
    text = text.substring(0, text.length - 1);
  }
  return text;
}

ParsedCommunityCatalog parseCommunityCatalogBody(Object? decoded) {
  final List<dynamic> entries;
  if (decoded is List) {
    entries = decoded;
  } else if (decoded is Map && decoded['works'] is List) {
    entries = decoded['works'] as List;
  } else {
    throw const FormatException('Catalog response was not a work list.');
  }

  final works = <CommunityWork>[];
  var skipped = 0;
  for (final entry in entries) {
    final work = CommunityWork.tryParse(entry);
    if (work == null || work.validationError != null) {
      skipped += 1;
      continue;
    }
    works.add(work);
  }
  return ParsedCommunityCatalog(works: works, skipped: skipped);
}

Future<List<CommunityWork>> loadBundledSeedWorks() async {
  final raw = await rootBundle.loadString(_seedAsset);
  final parsed = parseCommunityCatalogBody(jsonDecode(raw));
  if (parsed.skipped != 0 || parsed.works.isEmpty) {
    throw StateError('Bundled community seed failed palette or grid checks.');
  }
  return parsed.works;
}

class CommunityCatalogClient {
  CommunityCatalogClient({
    String? baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 8),
  })  : baseUrl = normalizeCommunityCatalogBaseUrl(
          baseUrl ?? CommunityCatalogConfig.baseUrl,
        ),
        _httpClient = httpClient;

  final String baseUrl;
  final Duration timeout;
  final http.Client? _httpClient;

  Future<CommunityCatalogSnapshot> load() async {
    List<CommunityWork> seed = const [];
    Object? seedError;
    try {
      seed = await loadBundledSeedWorks();
    } on Object catch (error) {
      seedError = error;
    }

    if (baseUrl.isEmpty) {
      if (seedError != null) {
        return CommunityCatalogSnapshot(
          works: seed,
          origin: CommunityCatalogOrigin.bundledSeed,
          note: 'Bundled sample catalog could not be read (${_shortError(seedError)}).',
        );
      }
      return CommunityCatalogSnapshot(
        works: seed,
        origin: CommunityCatalogOrigin.bundledSeed,
        note:
            'Bundled sample catalog. No community Worker address is set, so nothing was requested over the network.',
      );
    }

    try {
      final fetched = await _fetchRemote();
      if (fetched.works.isEmpty && fetched.skipped > 0) {
        return CommunityCatalogSnapshot(
          works: seed,
          origin: CommunityCatalogOrigin.remoteFellBackToSeed,
          note:
              'Online catalog had no works that match the palette or grid. Showing the bundled sample catalog.',
        );
      }
      final skippedNote = fetched.skipped > 0
          ? ' Some entries were skipped because they do not match the palette or grid.'
          : '';
      return CommunityCatalogSnapshot(
        works: fetched.works,
        origin: CommunityCatalogOrigin.remote,
        note: 'Online catalog.$skippedNote',
      );
    } on Object catch (error) {
      return CommunityCatalogSnapshot(
        works: seed,
        origin: CommunityCatalogOrigin.remoteFellBackToSeed,
        note:
            'Online catalog did not respond (${_shortError(error)}). Showing the bundled sample catalog.',
      );
    }
  }

  Future<ParsedCommunityCatalog> _fetchRemote() async {
    final uri = Uri.parse('$baseUrl/v1/works');
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      throw const FormatException('Community catalog address must be http or https.');
    }
    final client = _httpClient ?? http.Client();
    try {
      final response = await client
          .get(uri, headers: const {'accept': 'application/json'})
          .timeout(timeout);
      if (response.statusCode != 200) {
        throw CommunityCatalogException('Catalog responded ${response.statusCode}.');
      }
      return parseCommunityCatalogBody(jsonDecode(response.body));
    } finally {
      if (_httpClient == null) {
        client.close();
      }
    }
  }
}

class CommunityCatalogException implements Exception {
  final String message;
  const CommunityCatalogException(this.message);

  @override
  String toString() => message;
}

String _shortError(Object error) {
  final text = error.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  if (text.length <= 120) return text;
  return '${text.substring(0, 117)}...';
}
