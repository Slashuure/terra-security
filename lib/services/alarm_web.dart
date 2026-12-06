import 'dart:convert';
import 'dart:html' as html;
import 'dart:math' as math;
import 'dart:typed_data';

import '../i18n.dart';
/// Web siren built on an `<audio>` element.
///
/// `dart:web_audio` is not available on every Dart web target (FlutLab's
/// analyzer rejects it outright), so the siren is a generated WAV file played
/// by a normal audio element. No package, no asset file, no network request.
///
/// Browsers block audible playback until the page has been interacted with,
/// which is why the alarm is armed by an explicit "Enable alarm sound" tap.
/// [start] reports a real failure message when the browser still refuses, so
/// the UI never claims the alarm is ringing when it is not.
class AlarmPlayer {
  /// A 1.1 s two-tone loop generated once and reused.
  static final String _sirenUri = _buildSirenUri();

  html.AudioElement? _audio;
  bool _playing = false;
  String? _lastError;

  bool get supported => true;

  bool get playing => _playing;

  String? get lastError => _lastError;

  /// Prepares the element. Must be called from a tap so the browser records
  /// the user gesture that later allows sound.
  Future<bool> unlock() async {
    try {
      _audio ??= _buildAudio();
      _lastError = null;
      return true;
    } catch (error) {
      _lastError = tr('This browser could not prepare audio: $error');
      return false;
    }
  }

  Future<bool> start() async {
    if (_playing) {
      return true;
    }
    try {
      final html.AudioElement audio = _audio ??= _buildAudio();
      audio
        ..loop = true
        ..volume = 0.4;
      await audio.play();
      _playing = true;
      _lastError = null;
      return true;
    } catch (error) {
      _playing = false;
      _lastError = tr('The browser blocked the alarm: $error');
      return false;
    }
  }

  void stop() {
    final html.AudioElement? audio = _audio;
    if (audio != null) {
      audio.pause();
      try {
        audio.currentTime = 0;
      } catch (_) {
        // Some browsers refuse seeking while the file is still loading.
      }
    }
    _playing = false;
  }

  void dispose() {
    stop();
    try {
      _audio?.remove();
    } catch (_) {
      // The element may already be detached.
    }
    _audio = null;
  }

  html.AudioElement _buildAudio() {
    final html.AudioElement audio = html.AudioElement();
    audio
      ..src = _sirenUri
      ..loop = true
      ..preload = 'auto';
    return audio;
  }
}

/// Builds a small mono 16-bit WAV: 0.55 s at 640 Hz, then 0.55 s at 980 Hz,
/// with short fades so the loop seam does not click.
String _buildSirenUri() {
  const int sampleRate = 8000;
  const int toneSamples = 4400; // 0.55 s
  const int totalSamples = toneSamples * 2;
  const int fadeSamples = 120; // 15 ms

  final ByteData pcm = ByteData(totalSamples * 2);
  for (int i = 0; i < totalSamples; i++) {
    final int local = i % toneSamples;
    final double frequency = (i ~/ toneSamples).isEven ? 640 : 980;
    final int edge = math.min(local, toneSamples - local);
    final double fade = edge < fadeSamples ? edge / fadeSamples : 1.0;
    final double sample =
        math.sin(2 * math.pi * frequency * local / sampleRate) * 0.6 * fade;
    pcm.setInt16(i * 2, (sample * 32767).round(), Endian.little);
  }

  final int dataLength = pcm.lengthInBytes;
  final ByteData header = ByteData(44);
  void ascii(int offset, String value) {
    for (int i = 0; i < value.length; i++) {
      header.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  header.setUint32(4, 36 + dataLength, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  header.setUint32(16, 16, Endian.little); // PCM header size
  header.setUint16(20, 1, Endian.little); // PCM
  header.setUint16(22, 1, Endian.little); // mono
  header.setUint32(24, sampleRate, Endian.little);
  header.setUint32(28, sampleRate * 2, Endian.little); // byte rate
  header.setUint16(32, 2, Endian.little); // block align
  header.setUint16(34, 16, Endian.little); // bits per sample
  ascii(36, 'data');
  header.setUint32(40, dataLength, Endian.little);

  final Uint8List file = Uint8List(44 + dataLength)
    ..setRange(0, 44, header.buffer.asUint8List())
    ..setRange(44, 44 + dataLength, pcm.buffer.asUint8List());

  return tr('data:audio/wav;base64,${base64Encode(file)}');
}

AlarmPlayer createAlarmPlayer() => AlarmPlayer();
