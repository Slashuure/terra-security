import 'dart:io';
import 'dart:typed_data';

import 'picked_image.dart';

import '../i18n.dart';
/// Desktop / mobile builds have no package-free file picker, so the AI screen
/// offers a path field instead. This flag drives that UI.
const bool canPickFromDevice = false;

Future<PickedImage?> pickImageFromDevice() async {
  return null;
}

/// Reads an image from a local path (desktop / mobile).
Future<PickedImage?> readImageFromPath(String path) async {
  final String trimmed = path.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  final File file = File(trimmed);
  if (!await file.exists()) {
    return null;
  }
  final Uint8List bytes = await file.readAsBytes();
  if (bytes.isEmpty) {
    return null;
  }
  final List<String> segments = file.uri.pathSegments;
  final String name = segments.isEmpty ? tr('frame.jpg') : segments.last;
  return PickedImage(name: name, bytes: bytes);
}
