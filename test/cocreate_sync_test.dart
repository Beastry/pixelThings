import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_things/core/cocreate/cocreate_protocol.dart';
import 'package:pixel_things/core/cocreate/cocreate_session.dart';
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/screens/pixel_editor_screen.dart';

void noop() {}

void main() {
  test('hand draw and co-create share the 32x16 palette grid', () {
    const editor = PixelEditorScreen(onBack: noop);
    expect(editor.canvasWidth, CocreateBoard.width);
    expect(editor.canvasHeight, CocreateBoard.height);
    expect(editor.sourceLabel, 'hand-draw');
    expect(editor.cocreate, isNull);
    expect(PixelPalette.fullPalette, hasLength(CocreateBoard.paletteSize));
    expect(PixelPalette.fullPalette.first, PixelPalette.background);
    expect(PixelPalette.fullPalette[4], PixelPalette.amberMedium);
  });

  test('later cell write wins and a different cell stays', () {
    final board = CocreateBoard.blank();
    board.apply(const [
      CocreateCell(1, 1, 4),
      CocreateCell(1, 1, 9),
      CocreateCell(2, 3, 8),
    ]);
    expect(board.colorIndexAt(1, 1), 9);
    expect(board.colorIndexAt(2, 3), 8);
    expect(board.encode()[CocreateBoard.offset(1, 1)], '9');

    final saved = board.toSavedArt('AB23CD');
    expect(saved.title, cocreateArtTitle('AB23CD'));
    expect(saved.source, cocreateSource);
    expect(saved.width, CocreateBoard.width);
    expect(saved.height, CocreateBoard.height);
    expect(saved.pixels, hasLength(CocreateBoard.width * CocreateBoard.height));
    expect(
      saved.pixels[CocreateBoard.offset(1, 1)],
      PixelPalette.fullPalette[9],
    );
    expect(saved.pixels[CocreateBoard.offset(2, 3)], PixelPalette.accentRed);

    PixelArtLibrary.instance.add(saved);
    expect(PixelArtLibrary.instance.items.first.source, cocreateSource);
    expect(PixelArtLibrary.instance.items.first.title, 'CO-CREATE AB23CD');
  });

  test('two local sessions show both strokes on one board', () {
    final room = _RoomStandIn();
    final first = room.join('aaaa');
    final second = room.join('bbbb');
    expect(first.peers, 2);
    expect(second.peers, 2);
    expect(first.status, 'live');
    expect(second.participantId, 'bbbb');

    room.stroke(const [CocreateCell(1, 1, 4)]);
    room.stroke(const [CocreateCell(2, 3, 8)]);

    expect(first.board.colorIndexAt(1, 1), 4);
    expect(second.board.colorIndexAt(1, 1), 4);
    expect(first.board.colorIndexAt(2, 3), 8);
    expect(second.board.colorIndexAt(2, 3), 8);
    expect(first.board.encode(), second.board.encode());
    expect(first.board.encode(), room.board.encode());
    expect(first.board.revision, 2);
    expect(second.board.revision, 2);

    room.stroke(const [CocreateCell(1, 1, 5)]);
    room.stroke(const [CocreateCell(1, 1, 9)]);
    expect(first.board.colorIndexAt(1, 1), 9);
    expect(second.board.colorIndexAt(1, 1), 9);
    expect(first.board.colorIndexAt(2, 3), 8);
    expect(
      first.board.toSavedArt('AB23CD').pixels,
      second.board.toSavedArt('AB23CD').pixels,
    );

    final echoed = first.drainPaints();
    expect(echoed.last.colorIndex, 9);
  });

  test('a skipped revision asks for a fresh snapshot', () {
    final session = CocreateSession(
      roomId: 'AB23CD',
      board: CocreateBoard.blank(),
    );
    session.ingest(
      jsonEncode({
        'type': 'paint',
        'revision': 2,
        'cells': [
          {'x': 0, 'y': 0, 'c': 3},
        ],
      }),
    );
    expect(session.needsRefresh, isTrue);
    expect(session.board.revision, 2);
    expect(session.board.colorIndexAt(0, 0), 3);

    session.ingest(
      jsonEncode({
        'type': 'paint',
        'revision': 2,
        'cells': [
          {'x': 0, 'y': 0, 'c': 1},
        ],
      }),
    );
    expect(session.board.colorIndexAt(0, 0), 3);

    final fresh = CocreateBoard.decode(
      cells: session.board.encode(),
      revision: 4,
    );
    fresh.apply(const [CocreateCell(4, 4, 7)]);
    fresh.revision = 4;
    session.ingest(
      CocreateSnapshot(
        roomId: 'AB23CD',
        board: fresh,
      ).toSnapshotFrame(peers: 2),
    );
    expect(session.needsRefresh, isFalse);
    expect(session.board.revision, 4);
    expect(session.board.colorIndexAt(4, 4), 7);
    expect(session.peers, 2);
    expect(session.takeSnapshot(), isTrue);
  });

  test('room codes and worker origins stay explicit', () {
    expect(isRoomId('AB23CD'), isTrue);
    expect(isRoomId(normalizeRoomId(' ab23cd ')), isTrue);
    expect(isRoomId('IIIIII'), isFalse);
    expect(isRoomId('OOOOOO'), isFalse);
    expect(isRoomId('000000'), isFalse);
    expect(isRoomId('111111'), isFalse);
    expect(isRoomId('ABCDE'), isFalse);

    expect(parseCocreateBase(''), isNull);
    expect(
      parseCocreateBase('http://127.0.0.1:8787'),
      Uri.parse('http://127.0.0.1:8787'),
    );
    expect(
      parseCocreateBase('http://127.0.0.1:8787/ignored'),
      Uri.parse('http://127.0.0.1:8787/ignored'),
    );
    expect(
      cocreateCreateUri(Uri.parse('http://127.0.0.1:8787')),
      Uri.parse('http://127.0.0.1:8787/rooms'),
    );
    expect(
      cocreateWebSocketUri(Uri.parse('http://127.0.0.1:8787'), 'AB23CD'),
      Uri.parse('ws://127.0.0.1:8787/rooms/AB23CD/ws'),
    );
    expect(
      cocreateWebSocketUri(Uri.parse('https://example.test'), 'AB23CD'),
      Uri.parse('wss://example.test/rooms/AB23CD/ws'),
    );

    final prefixed = parseCocreateBase(
      'https://beastry.app/pixelthings/cocreate/',
    );
    expect(prefixed, Uri.parse('https://beastry.app/pixelthings/cocreate'));
    expect(
      cocreateCreateUri(prefixed!),
      Uri.parse('https://beastry.app/pixelthings/cocreate/rooms'),
    );
    expect(
      cocreateRoomUri(prefixed, 'AB23CD'),
      Uri.parse('https://beastry.app/pixelthings/cocreate/rooms/AB23CD'),
    );
    expect(
      cocreateWebSocketUri(prefixed, 'AB23CD'),
      Uri.parse('wss://beastry.app/pixelthings/cocreate/rooms/AB23CD/ws'),
    );
  });
}

/// Single-threaded stand-in for the Durable Object: strokes apply in call
/// order and the resulting paint is delivered to every session, including
/// the sender. The Worker test covers the real Durable Object.
class _RoomStandIn {
  final board = CocreateBoard.blank();
  final sessions = <CocreateSession>[];

  CocreateSession join(String participantId) {
    final session = CocreateSession(
      roomId: 'AB23CD',
      board: CocreateBoard.decode(
        cells: board.encode(),
        revision: board.revision,
      ),
    );
    sessions.add(session);
    session.ingest(
      jsonEncode({
        'type': 'snapshot',
        'roomId': 'AB23CD',
        'width': CocreateBoard.width,
        'height': CocreateBoard.height,
        'revision': board.revision,
        'cells': board.encode(),
        'peers': sessions.length,
        'participantId': participantId,
        'conflict': cocreateConflictRule,
      }),
    );
    final peers = jsonEncode({'type': 'peers', 'peers': sessions.length});
    for (final other in sessions) {
      other.ingest(peers);
    }
    return session;
  }

  void stroke(List<CocreateCell> cells) {
    board.apply(cells);
    board.revision += 1;
    final raw = jsonEncode({
      'type': 'paint',
      'revision': board.revision,
      'cells': [
        for (final cell in cells)
          {'x': cell.x, 'y': cell.y, 'c': cell.colorIndex},
      ],
    });
    for (final session in sessions) {
      session.ingest(raw);
    }
  }
}
