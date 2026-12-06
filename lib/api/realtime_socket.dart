/// SDK-only WebSocket implementation for the prepared realtime channel.
export 'realtime_socket_stub.dart'
    if (dart.library.html) 'realtime_socket_web.dart';