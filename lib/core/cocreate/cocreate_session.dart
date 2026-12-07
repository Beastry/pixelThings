import 'package:flutter/foundation.dart';
import 'package:pixel_things/core/cocreate/cocreate_protocol.dart';

/// Client view of one room. The WebSocket client delivers text frames here.
/// Paint messages are applied in arrival order, which is the Durable Object's
/// order. A repeated revision is ignored. A gap sets [needsRefresh] so the
/// client can replace the grid with a snapshot.
class CocreateSession extends ChangeNotifier {
  CocreateSession({required this.roomId, required this.board});

  final String roomId;
  CocreateBoard board;
  int peers = 0;
  String status = 'connecting';
  String? participantId;
  String? lastError;
  bool needsRefresh = false;

  final List<List<CocreateCell>> _paintQueue = [];
  int _epoch = 0;
  int _seenEpoch = 0;

  void note(String nextStatus, String message) {
    status = nextStatus;
    lastError = message;
    notifyListeners();
  }

  String get statusLabel {
    switch (status) {
      case 'live':
        return 'LIVE';
      case 'connecting':
        return 'CONNECTING';
      case 'closed':
        return 'CLOSED';
      case 'disconnected':
        return 'DISCONNECTED';
      default:
        return 'ERROR';
    }
  }

  void ingest(String raw) {
    final message = parseRoomMessage(raw);
    if (message == null) {
      lastError = 'Unreadable room message.';
      status = 'error';
      notifyListeners();
      return;
    }
    switch (message.type) {
      case 'snapshot':
        final next = message.board;
        if (next == null) {
          lastError = message.error ?? 'Snapshot was incomplete.';
          status = 'error';
          notifyListeners();
          return;
        }
        board = next;
        peers = message.peers ?? peers;
        participantId = message.participantId ?? participantId;
        status = 'live';
        needsRefresh = false;
        lastError = null;
        _epoch += 1;
        _paintQueue.clear();
      case 'paint':
        final revision = message.revision ?? board.revision + 1;
        if (revision <= board.revision) return;
        if (revision > board.revision + 1) needsRefresh = true;
        try {
          board.apply(message.cells);
        } on CocreateException catch (error) {
          lastError = error.message;
          status = 'error';
          notifyListeners();
          return;
        }
        board.revision = revision;
        _paintQueue.add(message.cells);
        status = 'live';
      case 'peers':
        peers = message.peers ?? peers;
      case 'error':
        lastError = message.error ?? 'The room rejected a stroke.';
        status = 'error';
      default:
        lastError = message.error ?? 'Unsupported room message.';
        status = 'error';
    }
    notifyListeners();
  }

  /// True once per snapshot the UI has not drawn yet.
  bool takeSnapshot() {
    if (_seenEpoch == _epoch) return false;
    _seenEpoch = _epoch;
    _paintQueue.clear();
    return true;
  }

  List<CocreateCell> drainPaints() {
    if (_paintQueue.isEmpty) return const [];
    final cells = <CocreateCell>[for (final stroke in _paintQueue) ...stroke];
    _paintQueue.clear();
    return cells;
  }
}
