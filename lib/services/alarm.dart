/// Emergency alarm sound without any third-party package.
///
/// * web: a real two-tone siren played from a generated WAV by an audio
///   element (no Web Audio import, which FlutLab's analyzer rejects)
/// * Android / iOS / desktop: a repeating system sound plus a vibration pulse
///   on every beat ([AlarmPlayer] in `alarm_native.dart`), because Flutter core
///   cannot loop an audio file on a phone without a package
/// * any other target: reports `supported == false` instead of silently doing
///   nothing, so the UI can explain what is missing
///
/// Browsers block audio until the user interacts with the page, which is why
/// the alarm is armed by an explicit "Enable alarm sound" button. `unlock()`
/// must therefore be called from a tap on web.
export 'alarm_stub.dart'
    if (dart.library.io) 'alarm_native.dart'
    if (dart.library.html) 'alarm_web.dart';
