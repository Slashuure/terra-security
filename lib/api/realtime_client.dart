import 'dart:async';
import 'dart:convert';

import 'api_config.dart';
import 'realtime_socket.dart';

import '../i18n.dart';
/// Realtime event channel for camera status, alerts, incidents and maintenance.
///
/// Not wired into the demo screens yet: the current demo updates locally and
/// has no backend to connect to. Once FastAPI is running this class is the
/// single place that owns the socket, parses events and reports connection
/// health. Screens should listen to [events] and reload their own state.
class TerraRealtimeClient {
  TerraRealtimeClient({this.authToken});

  final String? authToken;
  final RealtimeSocket _socket = RealtimeSocket();
  final StreamController<Map<String, dynamic>> _events =
      StreamController<Map<String, dynamic>>.broadcast();

  String _status = tr('offline');
  bool _disposed = false;

  Stream<Map<String, dynamic>> get events => _events.stream;
  String get status => _status;

  Future<void> connect() async {
    _socket.onStatus = (String status) {
      _status = status;
      if (status == 'connected') {
        _sendAuthFrame();
      }
    };
    _socket.onMessage = _handleMessage;
    await _socket.connect(ApiConfig.realtime());
  }

  void _sendAuthFrame() {
    final String? token = authToken;
    if (token != null && token.isNotEmpty) {
      // The server validates this frame before subscribing the socket. A
      // cookie-based production auth can omit the token entirely.
      _socket.send(<String, dynamic>{'type': 'auth', 'token': token});
    }
  }

  void sendPresence(String userId) {
    _socket.send(<String, dynamic>{'type': 'presence', 'user_id': userId});
  }

  void _handleMessage(String raw) {
    if (_disposed) {
      return;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map) {
        _events.add(decoded.map<String, dynamic>(
          (dynamic key, dynamic value) =>
              MapEntry<String, dynamic>(key.toString(), value),
        ));
      }
    } catch (_) {
      // Ignore malformed frames; one bad event must not kill the stream.
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await _socket.close();
    await _events.close();
  }
}