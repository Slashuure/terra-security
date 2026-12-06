/// One event from the realtime endpoint.
class RealtimeEvent {
  const RealtimeEvent({required this.type, required this.data});

  final String type;
  final String data;
}

/// Non-web fallback. Server-Sent Events need a browser EventSource or a
/// package; plain Dart has neither here, so the app reports that clearly
/// instead of pretending a socket is open.
class RealtimeConnection {
  bool get isSupported => false;

  void Function(RealtimeEvent event)? onEvent;
  void Function(String status)? onStatus;

  void connect(String url) {
    onStatus?.call('unsupported');
  }

  void close() {}
}
