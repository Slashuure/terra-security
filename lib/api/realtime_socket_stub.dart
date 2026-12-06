import 'dart:convert';
import 'dart:io' as io;

typedef RealtimeMessageHandler = void Function(String raw);
typedef RealtimeStatusHandler = void Function(String status);

/// Native WebSocket wrapper. Reconnects are intentionally left to the screen
/// that owns the connection so it can back off and refresh its data.
class RealtimeSocket {
  io.WebSocket? _socket;
  RealtimeMessageHandler? onMessage;
  RealtimeStatusHandler? onStatus;

  bool get isConnected => _socket?.readyState == io.WebSocket.open;

  Future<void> connect(Uri uri) async {
    await close();
    onStatus?.call('connecting');
    try {
      final io.WebSocket socket = await io.WebSocket.connect(uri.toString());
      _socket = socket;
      onStatus?.call('connected');
      socket.listen(
        (dynamic data) => onMessage?.call(data.toString()),
        onError: (Object error) => onStatus?.call('error'),
        onDone: () => onStatus?.call('disconnected'),
        cancelOnError: false,
      );
    } catch (_) {
      onStatus?.call('offline');
    }
  }

  void send(Map<String, dynamic> event) {
    if (isConnected) {
      _socket?.add(jsonEncode(event));
    }
  }

  Future<void> close() async {
    final io.WebSocket? socket = _socket;
    _socket = null;
    if (socket != null) {
      await socket.close();
    }
  }
}