/// Image input for the AI test panel.
///
/// Web builds can open a real file picker; other platforms read a path from
/// disk. Both are implemented with the SDK only - no image_picker package.
export 'picked_image.dart';
export 'image_source_stub.dart'
    if (dart.library.html) 'image_source_web.dart';
