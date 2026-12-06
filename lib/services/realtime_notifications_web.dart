import 'dart:html' as html;

/// One event from the realtime endpoint.
class RealtimeEvent {
  const RealtimeEvent({required this.type, required this.data});

  final String type;
  final String data;
}

/// Browser implementation of the prepared Server-Sent Events transport.
///
/// This is a real EventSource connection. It only opens when the app calls
/// `connect(url)`, which happens when an admin taps "Connect" in settings.
/// If no backend exists at that URL the browser reports an error and the UI
/// shows "Connection failed" - it never claims delivery succeeded.
class RealtimeConnection {
  html.EventSource? _source;

  bool get isSupported => true;

  void Function(RealtimeEvent event)? onEvent;
  void Function(String status)? onStatus;

  void connect(String url) {
    close();
    if (url.trim().isEmpty) {
      onStatus?.call('notConfigured');
      return;
    }

    try {
      onStatus?.call('connecting');
      final html.EventSource source = html.EventSource(url.trim());
      _source = source;

      source.onOpen.listen((html.Event _) {
        onStatus?.call('connected');
      });

      source.onError.listen((html.Event _) {
        onStatus?.call('error');
      });

      source.onMessage.listen((html.MessageEvent event) {
        onEvent?.call(
          RealtimeEvent(type: 'message', data: event.data?.toString() ?? ''),
        );
      });

      // Named events, if the backend uses `event: notification`.
      source.addEventListener('notification', (html.Event event) {
        final html.MessageEvent message = event as html.MessageEvent;
        onEvent?.call(
          RealtimeEvent(
            type: 'notification',
            data: message.data?.toString() ?? '',
          ),
        );
      });
    } catch (_) {
      onStatus?.call('error');
    }
  }

  void close() {
    _source?.close();
    _source = null;
    onStatus?.call('disconnected');
  }
}
