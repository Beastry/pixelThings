import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:pixel_things/core/cocreate/cocreate_protocol.dart';
import 'package:pixel_things/core/cocreate/cocreate_session.dart';

/// HTTP and WebSocket client for the co-create Worker.
/// [baseUrl] is the Worker base, such as `http://127.0.0.1:8787`.
/// A path on that base is kept and room routes are appended to it.
class CocreateConnection {
  CocreateConnection._(this.baseUrl, this.session);

  final Uri baseUrl;
  final CocreateSession session;
  WebSocket? _socket;
  StreamSubscription<dynamic>? _subscription;
  bool _closed = false;
  bool _refreshing = false;

  static Future<CocreateConnection> openNew(Uri baseUrl) async {
    final snapshot = await CocreateClient.createRoom(baseUrl);
    return _connect(baseUrl, snapshot);
  }

  static Future<CocreateConnection> join(Uri baseUrl, String roomId) async {
    final normalized = normalizeRoomId(roomId);
    if (!isRoomId(normalized)) {
      throw CocreateException(
        'Room code must be 6 characters from A-Z and 2-9, without I, O, 0, or 1.',
      );
    }
    final snapshot = await CocreateClient.fetchRoom(baseUrl, normalized);
    return _connect(baseUrl, snapshot);
  }

  static Future<CocreateConnection> _connect(
    Uri baseUrl,
    CocreateSnapshot snapshot,
  ) async {
    final session = CocreateSession(
      roomId: snapshot.roomId,
      board: snapshot.board,
    );
    final connection = CocreateConnection._(baseUrl, session);
    try {
      await connection._openSocket();
    } catch (error) {
      await connection.close();
      if (error is CocreateException) rethrow;
      throw CocreateException(
        'Could not connect to room ${snapshot.roomId}: $error',
      );
    }
    return connection;
  }

  Future<void> _openSocket() async {
    final uri = cocreateWebSocketUri(baseUrl, session.roomId);
    final WebSocket socket;
    try {
      socket = await WebSocket.connect(uri.toString())
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw CocreateException(
        'Timed out opening the room socket at $uri. Check the Worker origin.',
      );
    } on SocketException catch (error) {
      throw CocreateException(
        'Could not open the room socket at $uri (${error.message}).',
      );
    }
    _socket = socket;
    _subscription = socket.listen(
      _onData,
      onError: (Object error) {
        if (_closed) return;
        session.note('disconnected', 'Room connection error: $error');
      },
      onDone: () {
        if (_closed) return;
        session.note(
          'disconnected',
          'Connection to room ${session.roomId} closed. Join the same code to load the canvas.',
        );
      },
    );
    socket.add(jsonEncode({'type': 'hello'}));
  }

  void _onData(dynamic event) {
    session.ingest(event.toString());
    if (session.needsRefresh) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    if (_refreshing || _closed) return;
    _refreshing = true;
    session.needsRefresh = false;
    try {
      final fresh = await CocreateClient.fetchRoom(baseUrl, session.roomId);
      if (_closed) return;
      session.ingest(fresh.toSnapshotFrame());
    } on CocreateException catch (error) {
      session.note('error', error.message);
    } finally {
      _refreshing = false;
    }
  }

  void sendStroke(List<CocreateCell> cells) {
    if (cells.isEmpty || _closed) return;
    final socket = _socket;
    if (socket == null) {
      session.note('disconnected', 'Not connected to room ${session.roomId}.');
      return;
    }
    try {
      socket.add(encodeStroke(cells));
    } catch (error) {
      session.note('disconnected', 'Stroke was not sent: $error');
    }
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    session.status = 'closed';
    final subscription = _subscription;
    _subscription = null;
    final socket = _socket;
    _socket = null;
    await subscription?.cancel();
    if (socket != null) {
      try {
        await socket.close();
      } catch (_) {
        // The socket may already be closed.
      }
    }
  }
}

class CocreateClient {
  static Future<CocreateSnapshot> createRoom(Uri baseUrl) async {
    final response = await _send(
      http.post(
        cocreateCreateUri(baseUrl),
        headers: {'content-type': 'application/json'},
        body: '{}',
      ),
      baseUrl,
    );
    if (response.statusCode != 201) {
      throw CocreateException(_failure('Create room', response));
    }
    return _snapshot(response);
  }

  static Future<CocreateSnapshot> fetchRoom(Uri baseUrl, String roomId) async {
    final response = await _send(
      http.get(cocreateRoomUri(baseUrl, roomId)),
      baseUrl,
    );
    if (response.statusCode == 404) {
      throw CocreateException(
        'No room with code $roomId. Check the code, or create a new room.',
      );
    }
    if (response.statusCode != 200) {
      throw CocreateException(_failure('Open room', response));
    }
    return _snapshot(response);
  }

  static CocreateSnapshot _snapshot(http.Response response) {
    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw CocreateException(
        'Room response was not JSON (HTTP ${response.statusCode}).',
      );
    }
    if (decoded is! Map) {
      throw CocreateException('Room response was not a JSON object.');
    }
    return CocreateSnapshot.fromJson(decoded);
  }

  static Future<http.Response> _send(
    Future<http.Response> request,
    Uri baseUrl,
  ) async {
    try {
      return await request.timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw CocreateException(
        'Timed out reaching the co-create Worker at $baseUrl. Check the origin and that wrangler dev or the deployed Worker is running.',
      );
    } on SocketException catch (error) {
      throw CocreateException(
        'Could not reach the co-create Worker at $baseUrl (${error.message}).',
      );
    }
  }

  static String _failure(String action, http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['error'] is String) {
        return '$action failed (${response.statusCode}): ${decoded['error']}';
      }
    } on FormatException {
      // Fall through to the raw body. It is the useful debug detail.
    }
    final body = response.body.trim();
    final detail = body.length > 180 ? body.substring(0, 180) : body;
    if (detail.isEmpty) {
      return '$action failed with HTTP ${response.statusCode}.';
    }
    return '$action failed with HTTP ${response.statusCode}: $detail';
  }
}
