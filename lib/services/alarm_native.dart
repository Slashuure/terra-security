import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import '../i18n.dart';

/// Phone / desktop alarm without any third-party package.
///
/// * Android: a real two-tone siren from the Kotlin `ToneGenerator` behind the
///   `terra/alarm` method channel (`MainActivity.kt` + `AlarmSiren.kt` in the
///   Android folder), with a light repeating vibration from the same class.
///   The siren plays on `STREAM_ALARM`, so it is audible even when the phone is
///   in silent mode - that is what a siren is for.
/// * iOS / desktop: a repeating system sound plus a haptic pulse on every beat.
/// * Android build without the channel: falls back to the same system beep
///   instead of going silent, and reports why in [lastError].
///
/// Nothing here rings on its own: [start] is only called by `SecurityCenter`
/// for an armed alarm and an open critical/high emergency.
class AlarmPlayer {
  /// Implemented by `MainActivity.kt` in the generated Android folder.
  static const MethodChannel _channel = MethodChannel('terra/alarm');

  /// Fallback beat for targets without the native siren.
  static const Duration _beat = Duration(milliseconds: 650);

  Timer? _timer;
  bool _playing = false;
  bool _nativeReady = false;
  String? _lastError;

  bool get supported => true;

  bool get playing => _playing;

  String? get lastError => _lastError;

  /// Probes the native channel once. Never fails the arming itself: if the
  /// Kotlin side is missing, the beep fallback keeps the alarm audible.
  Future<bool> unlock() async {
    _lastError = null;
    if (!Platform.isAndroid) {
      return true;
    }
    try {
      final bool? ready = await _channel.invokeMethod<bool>('isAvailable');
      _nativeReady = ready ?? false;
    } on MissingPluginException {
      _nativeReady = false;
    } on PlatformException {
      _nativeReady = false;
    }
    if (!_nativeReady) {
      _lastError = tr('The native siren is not in this build, so the system '
          'beep is used instead.');
    }
    return true;
  }

  Future<bool> start() async {
    if (_playing) {
      return true;
    }
    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod<void>('start');
        _nativeReady = true;
        _playing = true;
        _lastError = null;
        return true;
      } on MissingPluginException {
        _nativeReady = false;
      } on PlatformException catch (error) {
        _nativeReady = false;
        _lastError = tr('The phone could not start the alarm: '
            '${error.message ?? error.code}');
      }
    }
    _playing = true;
    _soundBeat();
    _timer ??= Timer.periodic(_beat, (Timer timer) => _soundBeat());
    return true;
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    final bool wasPlaying = _playing;
    _playing = false;
    if (Platform.isAndroid && wasPlaying) {
      _channel.invokeMethod<void>('stop').catchError((Object error) {
        // The activity may already be gone; the native side stops on destroy.
      });
    }
  }

  void dispose() {
    stop();
  }

  /// Fallback beat: a system beep and, on iOS, a vibrate pulse.
  Future<void> _soundBeat() async {
    if (!_playing) {
      return;
    }
    try {
      if (Platform.isIOS) {
        await SystemSound.play(SystemSoundType.click);
        await HapticFeedback.vibrate();
      } else {
        await SystemSound.play(SystemSoundType.alert);
      }
    } catch (error) {
      _lastError = tr('This device could not sound the alarm: $error');
    }
  }
}

AlarmPlayer createAlarmPlayer() => AlarmPlayer();
