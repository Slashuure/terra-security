/// SDK-only HTTP transport for the prepared API layer.
///
/// Zero packages: `dart:html` on the Flutter web build and `dart:io` on
/// Android/iOS/desktop. The rest of `lib/api` depends only on this interface.
export 'transport_stub.dart'
    if (dart.library.html) 'transport_web.dart';