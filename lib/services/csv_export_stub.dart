import 'dart:io';

import 'package:flutter/services.dart';

import '../i18n.dart';
/// Copies the CSV to the clipboard and writes it to the system temp folder.
/// The returned sentence is shown in a toast, so it says exactly what happened.
Future<String> exportCsvFile({
  required String filename,
  required String csv,
}) async {
  await Clipboard.setData(ClipboardData(text: csv));

  try {
    final File file =
        File('${Directory.systemTemp.path}${Platform.pathSeparator}$filename');
    await file.writeAsString(csv);
    return tr('CSV copied and saved to ${file.path}');
  } catch (_) {
    return tr('CSV copied to the clipboard.');
  }
}
