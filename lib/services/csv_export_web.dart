import 'dart:convert';
import 'dart:html' as html;

import '../i18n.dart';
/// Downloads the CSV through the browser.
Future<String> exportCsvFile({
  required String filename,
  required String csv,
}) async {
  final html.Blob blob = html.Blob(
    <Object>[utf8.encode(csv)],
    'text/csv;charset=utf-8',
  );
  final String url = html.Url.createObjectUrlFromBlob(blob);

  final html.AnchorElement anchor = html.AnchorElement(href: url)
    ..download = filename
    ..style.display = 'none';

  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);

  return tr('Downloaded $filename');
}
