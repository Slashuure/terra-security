import 'dart:typed_data';

/// One image chosen by the operator for a test detection.
class PickedImage {
  const PickedImage({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}
