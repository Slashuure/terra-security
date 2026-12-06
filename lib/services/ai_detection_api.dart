import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'ai_transport.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// AI DETECTION API SERVICE
/// ---------------------------------------------------------------------------
/// A deliberately thin, replaceable layer between the Flutter UI and a future
/// Python backend (OpenCV + YOLO). Nothing in the widgets talks HTTP directly,
/// so swapping the backend or adding auth only touches this file.
///
/// Expected contract (all JSON):
///
///   GET  /health
///        -> {"status":"ok","model":"yolov8n.pt","device":"cpu"}
///
///   POST /detect            multipart/form-data
///        file: <image>
///        camera_id: <optional CAM-xx>
///        -> {"model":"yolov8n.pt","inference_ms":42,
///            "image_width":1280,"image_height":720,
///            "detections":[
///              {"label":"person","confidence":0.91,"box":[x,y,w,h]}
///            ]}
///        Boxes are normalised 0..1. Pixel boxes are normalised too when the
///        response includes image_width / image_height.
///
///   GET  /detections?limit=50
///        -> {"detections":[
///              {"id":"det-1","label":"person","confidence":0.9,
///               "camera_id":"CAM-01","timestamp":"2026-11-25T10:00:00Z",
///               "box":[x,y,w,h]}
///            ]}
///
/// Until a backend answers, the AI screen shows "Not connected" - it never
/// pretends a model is running.
/// ---------------------------------------------------------------------------

/// A readable failure. The UI shows `message` verbatim.
class AiApiException implements Exception {
  const AiApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// One bounding box, normalised to 0..1 of the image.
class AiDetectionBox {
  const AiDetectionBox({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final double x;
  final double y;
  final double width;
  final double height;

  factory AiDetectionBox.fromJson(
    Object? raw, {
    required int imageWidth,
    required int imageHeight,
  }) {
    double x = 0;
    double y = 0;
    double w = 0;
    double h = 0;

    if (raw is List && raw.length >= 4) {
      x = _toDouble(raw[0]);
      y = _toDouble(raw[1]);
      w = _toDouble(raw[2]);
      h = _toDouble(raw[3]);
    } else if (raw is Map) {
      x = _toDouble(raw['x']);
      y = _toDouble(raw['y']);
      w = _toDouble(raw['w'] ?? raw['width']);
      h = _toDouble(raw['h'] ?? raw['height']);
    }

    // Pixel coordinates are converted when the backend reports the image size.
    if (x > 1 || y > 1 || w > 1 || h > 1) {
      if (imageWidth > 0) {
        x /= imageWidth;
        w /= imageWidth;
      }
      if (imageHeight > 0) {
        y /= imageHeight;
        h /= imageHeight;
      }
    }

    return AiDetectionBox(
      x: _clamp01(x),
      y: _clamp01(y),
      width: _clamp01(w),
      height: _clamp01(h),
    );
  }

  /// "x 42% - y 18% - 12% x 30%" for the result list.
  String get summary {
    final int left = (x * 100).round();
    final int top = (y * 100).round();
    final int boxWidth = (width * 100).round();
    final int boxHeight = (height * 100).round();
    return tr('x $left% - y $top% - $boxWidth% x $boxHeight%');
  }
}

/// One detection returned by the model.
class AiDetection {
  const AiDetection({
    required this.label,
    required this.confidence,
    required this.box,
  });

  final String label;
  final double confidence;
  final AiDetectionBox box;

  factory AiDetection.fromJson(
    Map<String, dynamic> json, {
    required int imageWidth,
    required int imageHeight,
  }) {
    final Object? rawConfidence =
        json['confidence'] ?? json['score'] ?? json['conf'];
    double confidence = _toDouble(rawConfidence);
    if (confidence > 1) {
      confidence /= 100;
    }

    final Object? rawLabel = json['label'] ?? json['class'] ?? json['name'];
    final String label =
        rawLabel is String && rawLabel.isNotEmpty ? rawLabel : tr('object');

    return AiDetection(
      label: label,
      confidence: _clamp01(confidence),
      box: AiDetectionBox.fromJson(
        json['box'] ?? json['bbox'],
        imageWidth: imageWidth,
        imageHeight: imageHeight,
      ),
    );
  }

  String get confidenceLabel => '${(confidence * 100).round()}%';
}

/// The full reply from POST /detect.
class AiDetectionResult {
  const AiDetectionResult({
    required this.detections,
    required this.model,
    required this.inferenceMs,
    required this.imageWidth,
    required this.imageHeight,
    required this.receivedAt,
  });

  final List<AiDetection> detections;
  final String model;
  final int inferenceMs;
  final int imageWidth;
  final int imageHeight;
  final DateTime receivedAt;

  factory AiDetectionResult.fromJson(Map<String, dynamic> json) {
    final int imageWidth =
        _toDouble(json['image_width'] ?? json['width']).round();
    final int imageHeight =
        _toDouble(json['image_height'] ?? json['height']).round();

    final List<AiDetection> detections = <AiDetection>[];
    final Object? raw = json['detections'];
    if (raw is List) {
      for (final Object? item in raw) {
        if (item is Map) {
          detections.add(
            AiDetection.fromJson(
              Map<String, dynamic>.from(item),
              imageWidth: imageWidth,
              imageHeight: imageHeight,
            ),
          );
        }
      }
    }

    final Object? model = json['model'];
    final int inferenceMs = _toDouble(
      json['inference_ms'] ?? json['inference_time_ms'] ?? json['ms'],
    ).round();

    return AiDetectionResult(
      detections: detections,
      model: model is String && model.isNotEmpty ? model : tr('unknown model'),
      inferenceMs: inferenceMs,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      receivedAt: DateTime.now(),
    );
  }
}

/// Reply from GET /health.
class AiHealth {
  const AiHealth({
    required this.ok,
    required this.model,
    required this.device,
    required this.message,
  });

  final bool ok;
  final String model;
  final String device;
  final String message;

  factory AiHealth.fromJson(Map<String, dynamic> json) {
    final Object? status = json['status'];
    final String statusText = status is String ? status.toLowerCase() : '';
    final bool ok = statusText.isEmpty ||
        statusText == 'ok' ||
        statusText == 'healthy' ||
        statusText == 'ready';

    final Object? model = json['model'];
    final Object? device = json['device'];

    return AiHealth(
      ok: ok,
      model: model is String && model.isNotEmpty ? model : tr('unknown model'),
      device: device is String ? device : '',
      message: ok ? tr('Backend is answering.') : tr('Backend reported "$statusText".'),
    );
  }
}

/// One row of GET /detections (detection history stored by the backend).
class AiDetectionRecord {
  const AiDetectionRecord({
    required this.id,
    required this.label,
    required this.confidence,
    required this.cameraId,
    required this.time,
    required this.box,
  });

  final String id;
  final String label;
  final double confidence;
  final String cameraId;
  final DateTime time;
  final AiDetectionBox box;

  factory AiDetectionRecord.fromJson(Map<String, dynamic> json) {
    final Object? id = json['id'];
    final Object? label = json['label'] ?? json['class'];
    final Object? camera = json['camera_id'] ?? json['camera'];
    final Object? timestamp = json['timestamp'] ?? json['time'];

    double confidence = _toDouble(json['confidence'] ?? json['score']);
    if (confidence > 1) {
      confidence /= 100;
    }

    final int imageWidth =
        _toDouble(json['image_width'] ?? json['width']).round();
    final int imageHeight =
        _toDouble(json['image_height'] ?? json['height']).round();

    return AiDetectionRecord(
      id: id is String && id.isNotEmpty
          ? id
          : 'det-${DateTime.now().microsecondsSinceEpoch}',
      label: label is String && label.isNotEmpty ? label : tr('object'),
      confidence: _clamp01(confidence),
      cameraId: camera is String ? camera : '',
      time: timestamp is String
          ? (DateTime.tryParse(timestamp) ?? DateTime.now())
          : DateTime.now(),
      box: AiDetectionBox.fromJson(
        json['box'] ?? json['bbox'],
        imageWidth: imageWidth,
        imageHeight: imageHeight,
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// THE CLIENT
/// ---------------------------------------------------------------------------
class AiDetectionApi {
  AiDetectionApi({
    required String baseUrl,
    String apiKey = '',
    this.timeout = const Duration(seconds: 20),
  })  : _baseUrl = baseUrl,
        _apiKey = apiKey;

  final String _baseUrl;
  final String _apiKey;
  final Duration timeout;

  String get baseUrl => _baseUrl;

  String _url(String path) {
    String base = _baseUrl.trim();
    while (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    return tr('$base$path');
  }

  Map<String, String> _headers() {
    final Map<String, String> headers = <String, String>{
      'Accept': 'application/json',
    };
    if (_apiKey.trim().isNotEmpty) {
      headers['Authorization'] = 'Bearer ${_apiKey.trim()}';
    }
    return headers;
  }

  void _validate() {
    final String raw = _baseUrl.trim();
    if (raw.isEmpty) {
      throw const AiApiException('Enter the Python backend URL first.');
    }
    final Uri? uri = Uri.tryParse(raw);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw const AiApiException(
        'The backend URL must start with http:// or https://.',
      );
    }
  }

  /// Ping the backend. Throws [AiApiException] with a readable reason.
  Future<AiHealth> checkHealth() async {
    _validate();
    try {
      final HttpJsonResponse response = await httpGetJson(
        _url('/health'),
        headers: _headers(),
      ).timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AiApiException(
          'Health check returned HTTP ${response.statusCode}. '
          'Is /health implemented?',
        );
      }

      final Object? decoded = _tryDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return AiHealth.fromJson(decoded);
      }
      return  AiHealth(
        ok: true,
        model: 'unknown model',
        device: '',
        message: tr('Backend answered, but /health did not return JSON.'),
      );
    } on TimeoutException {
      throw const AiApiException('The backend did not answer in time.');
    } on AiApiException {
      rethrow;
    } catch (error) {
      throw AiApiException('Could not reach the backend: $error');
    }
  }

  /// Send one image to POST /detect and parse the boxes.
  Future<AiDetectionResult> detectImage({
    required Uint8List bytes,
    required String filename,
    String? cameraId,
  }) async {
    _validate();
    if (bytes.isEmpty) {
      throw const AiApiException('The selected image is empty.');
    }

    try {
      final Map<String, String> fields = <String, String>{};
      if (cameraId != null && cameraId.isNotEmpty) {
        fields['camera_id'] = cameraId;
      }

      final HttpJsonResponse response = await httpPostMultipart(
        _url('/detect'),
        fields: fields,
        fileField: 'file',
        filename: filename,
        bytes: bytes,
        headers: _headers(),
      ).timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AiApiException(
          'Detection failed with HTTP ${response.statusCode}. '
          '${_excerpt(response.body)}',
        );
      }

      final Object? decoded = _tryDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const AiApiException(
          'The backend reply was not JSON. Check the /detect contract.',
        );
      }
      return AiDetectionResult.fromJson(decoded);
    } on TimeoutException {
      throw const AiApiException('The backend did not answer in time.');
    } on AiApiException {
      rethrow;
    } catch (error) {
      throw AiApiException('Could not reach the backend: $error');
    }
  }

  /// Read the backend's stored detection history.
  Future<List<AiDetectionRecord>> fetchHistory({int limit = 50}) async {
    _validate();
    try {
      final HttpJsonResponse response = await httpGetJson(
        _url('/detections?limit=$limit'),
        headers: _headers(),
      ).timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AiApiException(
          'History returned HTTP ${response.statusCode}. '
          'Is /detections implemented?',
        );
      }

      final Object? decoded = _tryDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const AiApiException('The history endpoint did not return JSON.');
      }

      final List<AiDetectionRecord> records = <AiDetectionRecord>[];
      final Object? raw = decoded['detections'];
      if (raw is List) {
        for (final Object? item in raw) {
          if (item is Map) {
            records.add(
              AiDetectionRecord.fromJson(Map<String, dynamic>.from(item)),
            );
          }
        }
      }
      return records;
    } on TimeoutException {
      throw const AiApiException('The backend did not answer in time.');
    } on AiApiException {
      rethrow;
    } catch (error) {
      throw AiApiException('Could not reach the backend: $error');
    }
  }
}

// ---------------------------------------------------------------------------
// PARSING HELPERS
// ---------------------------------------------------------------------------

double _toDouble(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    return double.tryParse(value) ?? 0;
  }
  return 0;
}

double _clamp01(double value) {
  if (value < 0) {
    return 0;
  }
  if (value > 1) {
    return 1;
  }
  return value;
}

Object? _tryDecode(String body) {
  try {
    return jsonDecode(body);
  } catch (_) {
    return null;
  }
}

String _excerpt(String body) {
  final String flat = body.replaceAll('\n', ' ').trim();
  if (flat.length <= 140) {
    return flat;
  }
  return tr('${flat.substring(0, 140)}...');
}
