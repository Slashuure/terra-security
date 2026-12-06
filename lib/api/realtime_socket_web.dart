import 'dart:convert';
import 'dart:html' as html;

typedef RealtimeMessageHandler = void Function(String raw);
typedef RealtimeStatusHandler = void Function(String status);

/// Browser WebSocket wrapper used by the Flutter web build.
class RealtimeSocket {
  html.WebSocket? _socket;
  RealtimeMessageHandler? onMessage;
  RealtimeStatusHandler? onStatus;

  bool get isConnected => _socket?.readyState == html.WebSocket.OPEN;

  Future<void> connect(Uri uri) async {
    await close();
    onStatus?.call('connecting');
    try {
      final html.WebSocket socket = html.WebSocket(uri.toString());
      _socket = socket;
      socket.onOpen.listen((_) => onStatus?.call('connected'));
      socket.onMessage.listen(
        (html.MessageEvent event) => onMessage?.call(event.data.toString()),
      );
      socket.onError.listen((_) => onStatus?.call('error'));
      socket.onClose.listen((_) => onStatus?.call('disconnected'));
    } catch (_) {
      onStatus?.call('offline');
    }
  }

  void send(Map<String, dynamic> event) {
    if (isConnected) {
      _socket?.send(jsonEncode(event));
    }
  }

  Future<void> close() async {
    _socket?.close();
    _socket = null;
  }
}