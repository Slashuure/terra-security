/// CSV export that works on every platform without a package.
///
/// * web: triggers a real file download
/// * other platforms: copies the CSV to the clipboard and writes it to the
///   system temp folder, then reports the path
export 'csv_export_stub.dart'
    if (dart.library.html) 'csv_export_web.dart';
