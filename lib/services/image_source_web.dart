import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';

import 'picked_image.dart';

/// The browser build opens a real file picker.
const bool canPickFromDevice = true;

/// Opens the browser file picker and returns the chosen image.
/// Returns null when the operator cancels or the file cannot be read.
Future<PickedImage?> pickImageFromDevice() async {
  final html.FileUploadInputElement input = html.FileUploadInputElement()
    ..accept = 'image/*';
  input.click();

  final Completer<PickedImage?> completer = Completer<PickedImage?>();

  input.onChange.listen((html.Event event) {
    final List<html.File>? files = input.files;
    if (files == null || files.isEmpty) {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
      return;
    }

    final html.File file = files.first;
    final html.FileReader reader = html.FileReader();

    reader.onLoadEnd.listen((_) {
      if (completer.isCompleted) {
        return;
      }
      final Object? result = reader.result;
      if (result is ByteBuffer) {
        completer.complete(
          PickedImage(name: file.name, bytes: Uint8List.view(result)),
        );
      } else {
        completer.complete(null);
      }
    });

    reader.onError.listen((_) {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    });

    reader.readAsArrayBuffer(file);
  });

  return completer.future;
}

/// Not used on the web: the picker above is the way to choose a file.
Future<PickedImage?> readImageFromPath(String path) async {
  return null;
}
