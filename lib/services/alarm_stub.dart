/// Native (Android / iOS / desktop) alarm placeholder.
///
/// Playing a sound on those targets needs an audio plugin and bundled audio
/// files, which this zero-package project deliberately does not have. Rather
/// than faking a ringing state, [supported] is false and the UI tells the
/// operator to use the web console or the phone's own alarm.
class AlarmPlayer {
  bool get supported => false;

  bool get playing => false;

  String? get lastError => 'Audio alarms are available in the web build only.';

  Future<bool> unlock() async => false;

  Future<bool> start() async => false;

  void stop() {}

  void dispose() {}
}

AlarmPlayer createAlarmPlayer() => AlarmPlayer();
