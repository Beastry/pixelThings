import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';

/// Shared with the co-create Worker in `cloudflare/cocreate`.
/// Hand draw uses this same 32x16 grid and [PixelPalette.fullPalette].
const cocreateSource = 'co-create';

/// Wire value stored on room snapshots. See the Worker README.
const cocreateConflictRule = 'per-cell-last-write-wins';

const roomAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

class CocreateException implements Exception {
  CocreateException(this.message);

  final String message;

  @override
  String toString() => message;
}

class CocreateCell {
  const CocreateCell(this.x, this.y, this.colorIndex);

  final int x;
  final int y;
  final int colorIndex;
}

/// One room grid. [apply] is per-cell last-write-wins: later cells replace
/// earlier cells on the same coordinate, and different coordinates both stay.
class CocreateBoard {
  CocreateBoard.blank()
      : cells = List<int>.filled(width * height, 0),
        revision = 0;

  CocreateBoard._(this.cells, this.revision);

  static const width = 32;
  static const height = 16;
  static const paletteSize = 16;

  final List<int> cells;
  int revision;

  static int offset(int x, int y) => y * width + x;

  int colorIndexAt(int x, int y) => cells[offset(x, y)];

  factory CocreateBoard.decode({required String cells, required int revision}) {
    if (cells.length != width * height) {
      throw CocreateException(
        'Room grid is ${cells.length} cells. Co-create uses the hand-draw grid, ${width}x$height.',
      );
    }
    final parsed = <int>[];
    for (final unit in cells.codeUnits) {
      final index = int.tryParse(String.fromCharCode(unit), radix: 16);
      if (index == null || index >= paletteSize) {
        throw CocreateException(
          'Room grid contains a color outside the 16-color palette.',
        );
      }
      parsed.add(index);
    }
    return CocreateBoard._(parsed, revision);
  }

  void apply(List<CocreateCell> stroke) {
    for (final cell in stroke) {
      if (cell.x < 0 || cell.y < 0 || cell.x >= width || cell.y >= height) {
        throw CocreateException(
          'Cell ${cell.x},${cell.y} is outside the ${width}x$height grid.',
        );
      }
      if (cell.colorIndex < 0 || cell.colorIndex >= paletteSize) {
        throw CocreateException(
          'Color ${cell.colorIndex} is outside the 16-color palette.',
        );
      }
      cells[offset(cell.x, cell.y)] = cell.colorIndex;
    }
  }

  String encode() => cells.map((index) => index.toRadixString(16)).join();

  List<Color> toColors() {
    return [for (final index in cells) PixelPalette.fullPalette[index]];
  }

  SavedPixelArt toSavedArt(String roomId) {
    return SavedPixelArt(
      title: cocreateArtTitle(roomId),
      source: cocreateSource,
      width: width,
      height: height,
      pixels: toColors(),
    );
  }
}

String cocreateArtTitle(String roomId) => 'CO-CREATE $roomId';

String normalizeRoomId(String raw) => raw.trim().toUpperCase();

bool isRoomId(String roomId) {
  if (roomId.length != 6) return false;
  for (final unit in roomId.codeUnits) {
    if (!roomAlphabet.codeUnits.contains(unit)) return false;
  }
  return true;
}

/// Worker base URL. A path is kept and a trailing slash is removed.
/// Local hosts without a scheme use http. Other hosts use https.
Uri? parseCocreateBase(String raw) {
  var text = raw.trim();
  if (text.isEmpty) return null;
  if (!text.contains('://')) {
    final local = text.startsWith('127.0.0.1') || text.startsWith('localhost');
    text = '${local ? 'http' : 'https'}://$text';
  }
  final uri = Uri.tryParse(text);
  if (uri == null || uri.host.isEmpty) return null;
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  return Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    path: _cocreateBasePath(uri.path),
  );
}

String _cocreateBasePath(String path) {
  if (path.isEmpty || path == '/') return '';
  if (path.endsWith('/')) return path.substring(0, path.length - 1);
  return path;
}

String _cocreateRoomPath(Uri base, String suffix) {
  return '${_cocreateBasePath(base.path)}$suffix';
}

Uri cocreateCreateUri(Uri base) =>
    base.replace(path: _cocreateRoomPath(base, '/rooms'));

Uri cocreateRoomUri(Uri base, String roomId) =>
    base.replace(path: _cocreateRoomPath(base, '/rooms/$roomId'));

Uri cocreateWebSocketUri(Uri base, String roomId) {
  return base.replace(
    scheme: base.scheme == 'https' ? 'wss' : 'ws',
    path: _cocreateRoomPath(base, '/rooms/$roomId/ws'),
  );
}

String encodeStroke(List<CocreateCell> cells) {
  return jsonEncode({
    'type': 'stroke',
    'cells': [
      for (final cell in cells)
        {'x': cell.x, 'y': cell.y, 'c': cell.colorIndex},
    ],
  });
}

class ParsedRoomMessage {
  ParsedRoomMessage._({
    required this.type,
    this.board,
    this.revision,
    this.cells = const [],
    this.peers,
    this.participantId,
    this.error,
  });

  factory ParsedRoomMessage.snapshot({
    required CocreateBoard board,
    int? peers,
    String? participantId,
  }) {
    return ParsedRoomMessage._(
      type: 'snapshot',
      board: board,
      peers: peers,
      participantId: participantId,
    );
  }

  factory ParsedRoomMessage.paint({
    required List<CocreateCell> cells,
    int? revision,
  }) {
    return ParsedRoomMessage._(type: 'paint', cells: cells, revision: revision);
  }

  factory ParsedRoomMessage.peers(int peers) {
    return ParsedRoomMessage._(type: 'peers', peers: peers);
  }

  factory ParsedRoomMessage.error(String message) {
    return ParsedRoomMessage._(type: 'error', error: message);
  }

  final String type;
  final CocreateBoard? board;
  final int? revision;
  final List<CocreateCell> cells;
  final int? peers;
  final String? participantId;
  final String? error;
}

ParsedRoomMessage? parseRoomMessage(String raw) {
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    return null;
  }
  if (decoded is! Map) return null;
  final type = decoded['type'];
  if (type is! String) return null;
  switch (type) {
    case 'snapshot':
      final cells = decoded['cells'];
      final revision = decoded['revision'];
      if (cells is! String || revision is! int) {
        return ParsedRoomMessage.error('Snapshot was incomplete.');
      }
      final width = decoded['width'];
      final height = decoded['height'];
      if (width != CocreateBoard.width || height != CocreateBoard.height) {
        return ParsedRoomMessage.error(
          'Room grid is ${width}x$height. Co-create uses the hand-draw grid, 32x16.',
        );
      }
      try {
        return ParsedRoomMessage.snapshot(
          board: CocreateBoard.decode(cells: cells, revision: revision),
          peers: decoded['peers'] is int ? decoded['peers'] as int : null,
          participantId: decoded['participantId'] is String
              ? decoded['participantId'] as String
              : null,
        );
      } on CocreateException catch (error) {
        return ParsedRoomMessage.error(error.message);
      }
    case 'paint':
      final list = decoded['cells'];
      if (list is! List) {
        return ParsedRoomMessage.error('Paint message has no cells.');
      }
      final cells = <CocreateCell>[];
      for (final item in list) {
        if (item is! Map) {
          return ParsedRoomMessage.error('Paint cell was not an object.');
        }
        final x = item['x'];
        final y = item['y'];
        final color = item['c'];
        if (x is! int || y is! int || color is! int) {
          return ParsedRoomMessage.error(
            'Paint cell coordinates must be integers.',
          );
        }
        cells.add(CocreateCell(x, y, color));
      }
      final revision = decoded['revision'];
      return ParsedRoomMessage.paint(
        cells: cells,
        revision: revision is int ? revision : null,
      );
    case 'peers':
      final peers = decoded['peers'];
      if (peers is! int) {
        return ParsedRoomMessage.error('Peer count was missing.');
      }
      return ParsedRoomMessage.peers(peers);
    case 'error':
      final message = decoded['message'];
      return ParsedRoomMessage.error(
        message is String ? message : 'The room rejected a stroke.',
      );
    default:
      return ParsedRoomMessage.error('Unsupported room message.');
  }
}

class CocreateSnapshot {
  CocreateSnapshot({required this.roomId, required this.board});

  final String roomId;
  final CocreateBoard board;

  factory CocreateSnapshot.fromJson(Map<dynamic, dynamic> json) {
    final roomId = json['roomId'];
    final width = json['width'];
    final height = json['height'];
    final cells = json['cells'];
    final revision = json['revision'];
    if (roomId is! String || !isRoomId(roomId)) {
      throw CocreateException('Room response did not include a room code.');
    }
    if (width != CocreateBoard.width || height != CocreateBoard.height) {
      throw CocreateException(
        'Room grid is ${width}x$height. Co-create uses the hand-draw grid, 32x16.',
      );
    }
    if (cells is! String || revision is! int) {
      throw CocreateException('Room response did not include a grid.');
    }
    return CocreateSnapshot(
      roomId: roomId,
      board: CocreateBoard.decode(cells: cells, revision: revision),
    );
  }

  String toSnapshotFrame({int peers = 0, String participantId = ''}) {
    return jsonEncode({
      'type': 'snapshot',
      'roomId': roomId,
      'width': CocreateBoard.width,
      'height': CocreateBoard.height,
      'revision': board.revision,
      'cells': board.encode(),
      'peers': peers,
      'participantId': participantId,
      'conflict': cocreateConflictRule,
    });
  }
}
