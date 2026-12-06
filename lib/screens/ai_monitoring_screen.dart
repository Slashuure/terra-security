import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../models.dart';
import '../security_center.dart';
import '../services/ai_detection_api.dart';
import '../services/image_source.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/incident_widgets.dart';

/// ---------------------------------------------------------------------------
/// AI MONITORING
/// ---------------------------------------------------------------------------
/// The frontend half of the AI detection module.
///
/// IMPORTANT: this app contains NO AI model. Detections can only come from a
/// Python backend (OpenCV + YOLO) that the operator runs and points this screen
/// at. Until that backend answers, the screen stays in a "Not connected" state
/// and shows the contract the backend has to implement - it never invents a
/// detection.
///
/// The one thing that IS real without a backend is the sample detection history
/// at the bottom, which is labelled SAMPLE on every row.
/// ---------------------------------------------------------------------------
class AiMonitoringScreen extends StatefulWidget {
  const AiMonitoringScreen({super.key});

  @override
  State<AiMonitoringScreen> createState() => _AiMonitoringScreenState();
}

class _AiMonitoringScreenState extends State<AiMonitoringScreen> {
  final TextEditingController _urlController =
      TextEditingController(text: tr('http://127.0.0.1:8000'));
  final TextEditingController _keyController = TextEditingController();
  final TextEditingController _pathController = TextEditingController();

  AiDetectionApi? _api;
  AiHealth? _health;
  String? _connectionError;
  bool _checking = false;

  PickedImage? _image;
  double _imageAspect = 16 / 9;
  AiDetectionResult? _result;
  String? _detectError;
  bool _detecting = false;

  List<AiDetectionRecord> _history = <AiDetectionRecord>[];
  String? _historyError;
  bool _loadingHistory = false;

  String? _cameraId;

  @override
  void dispose() {
    _urlController.dispose();
    _keyController.dispose();
    _pathController.dispose();
    super.dispose();
  }

  // -------------------------------------------------------------------------
  // ACTIONS
  // -------------------------------------------------------------------------

  Future<void> _connect() async {
    if (_checking) {
      return;
    }
    setState(() {
      _checking = true;
      _connectionError = null;
    });

    final AiDetectionApi api = AiDetectionApi(
      baseUrl: _urlController.text.trim(),
      apiKey: _keyController.text.trim(),
    );

    try {
      final AiHealth health = await api.checkHealth();
      if (!mounted) {
        return;
      }
      setState(() {
        _api = api;
        _health = health;
        _checking = false;
      });
      showToast(context, tr('Connected: ${health.model}'));
    } on AiApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _api = null;
        _health = null;
        _connectionError = error.message;
        _checking = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _api = null;
        _health = null;
        _connectionError = tr('$error');
        _checking = false;
      });
    }
  }

  Future<void> _pickImage() async {
    final PickedImage? picked = await pickImageFromDevice();
    if (!mounted) {
      return;
    }
    if (picked == null) {
      showToast(
        context,
        canPickFromDevice
            ? tr('No image selected.')
            : tr('The file picker is only in the browser build. Enter a path below.'),
      );
      return;
    }
    await _useImage(picked);
  }

  Future<void> _loadFromPath() async {
    final PickedImage? picked = await readImageFromPath(_pathController.text);
    if (!mounted) {
      return;
    }
    if (picked == null) {
      showToast(context, tr('Could not read that path.'));
      return;
    }
    await _useImage(picked);
  }

  Future<void> _useImage(PickedImage picked) async {
    final double aspect = await _aspectOf(picked.bytes);
    if (!mounted) {
      return;
    }
    setState(() {
      _image = picked;
      _imageAspect = aspect;
      _result = null;
      _detectError = null;
    });
  }

  /// Reads the real pixel aspect ratio so bounding boxes line up exactly.
  Future<double> _aspectOf(Uint8List bytes) async {
    try {
      final ui.Codec codec = await ui.instantiateImageCodec(bytes);
      final ui.FrameInfo frame = await codec.getNextFrame();
      final int width = frame.image.width;
      final int height = frame.image.height;
      frame.image.dispose();
      codec.dispose();
      if (width <= 0 || height <= 0) {
        return 16 / 9;
      }
      return width / height;
    } catch (_) {
      return 16 / 9;
    }
  }

  Future<void> _runDetection() async {
    final PickedImage? image = _image;
    final AiDetectionApi? api = _api;

    if (image == null) {
      showToast(context, tr('Choose a test image first.'));
      return;
    }
    if (api == null) {
      showToast(context, tr('Connect the Python backend first.'));
      return;
    }

    setState(() {
      _detecting = true;
      _detectError = null;
    });

    try {
      final AiDetectionResult result = await api.detectImage(
        bytes: image.bytes,
        filename: image.name,
        cameraId: _cameraId,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _result = result;
        _detecting = false;
      });
    } on AiApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _result = null;
        _detectError = error.message;
        _detecting = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _result = null;
        _detectError = tr('$error');
        _detecting = false;
      });
    }
  }

  Future<void> _loadHistory() async {
    final AiDetectionApi? api = _api;
    if (api == null) {
      showToast(context, tr('Connect the Python backend first.'));
      return;
    }

    setState(() {
      _loadingHistory = true;
      _historyError = null;
    });

    try {
      final List<AiDetectionRecord> records = await api.fetchHistory();
      if (!mounted) {
        return;
      }
      setState(() {
        _history = records;
        _loadingHistory = false;
      });
      if (records.isEmpty) {
        showToast(context, tr('The backend has no detections stored yet.'));
      }
    } on AiApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _historyError = error.message;
        _loadingHistory = false;
      });
    }
  }

  void _raiseIncident(AiDetection detection, String cameraId) {
    if (cameraId.isEmpty) {
      showToast(context, tr('Pick a camera first.'));
      return;
    }
    final SecurityCenter center = SecurityScope.of(context);
    final AlertEvent? incident = center.raiseIncident(
      cameraId: cameraId,
      kind: _kindFor(detection.label),
      severity: detection.confidence >= 0.85
          ? AlertSeverity.high
          : (detection.confidence >= 0.6
              ? AlertSeverity.medium
              : AlertSeverity.low),
      message:
          tr('${detection.label} detected by the AI backend (${detection.confidenceLabel} confidence).'),
    );
    if (incident == null) {
      showToast(context, center.denyMessage(Permission.createIncidents));
      return;
    }
    showToast(context, tr('Raised ${incident.id} from that detection.'));
  }

  AlertKind _kindFor(String label) {
    final String value = label.toLowerCase();
    if (value.contains('fire') || value.contains('smoke')) {
      return AlertKind.fire;
    }
    if (value.contains('person') || value.contains('intruder')) {
      return AlertKind.intrusion;
    }
    if (value.contains('tamper')) {
      return AlertKind.tamper;
    }
    if (value.contains('medical') || value.contains('fall')) {
      return AlertKind.medical;
    }
    return AlertKind.motion;
  }

  // -------------------------------------------------------------------------
  // BUILD
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final bool connected = _api != null && _health != null;

    final String cameraId = _cameraId ??
        (center.cameras.isEmpty ? '' : center.cameras.first.id);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // ---------------------------------------------------------------
          // Header
          // ---------------------------------------------------------------
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    MonoText(
                      'AI MONITORING',
                      size: 8.5,
                      color: AppColors.lime,
                      letterSpacing: 1.1,
                    ),
                    const SizedBox(height: 7),
                    Text(tr('AI detection'), style: AppText.h1),
                    const SizedBox(height: 5),
                    Text(
                      tr('Person, motion, intrusion and restricted-area detections ''from your own model.'),
                      style: AppText.small.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TerraPill(
                label: connected ? tr('Connected') : tr('Not connected'),
                color: connected ? AppColors.online : AppColors.warning,
                background: AppColors.surfaceHigh,
                size: 8,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ---------------------------------------------------------------
          // Honesty banner
          // ---------------------------------------------------------------
          TerraCard(
            padding: const EdgeInsets.all(12),
            borderColor: (connected ? AppColors.online : AppColors.warning)
                .withAlpha(70),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                IconTile(
                  Icons.info_outline,
                  size: 30,
                  iconSize: 15,
                  color: connected ? AppColors.online : AppColors.warning,
                  background: AppColors.surfaceHigh,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    connected
                        ? tr('A backend answered. Detections below come from that '
                            'model; anything that fails is reported as an error, '
                            'never invented.')
                        : 'No AI model runs in this app. Detection needs a Python '
                            'backend (OpenCV + YOLO) that you run and point this '
                            'screen at. Nothing is detected until it answers.',
                    style: AppText.micro.copyWith(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---------------------------------------------------------------
          // Capabilities
          // ---------------------------------------------------------------
           SectionHeader(title: tr('Detection capabilities')),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final int columns = constraints.maxWidth >= 760 ? 3 : 2;
              const double gap = 8;
              final double width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;

              const List<List<Object>> capabilities = <List<Object>>[
                <Object>['Person detection', Icons.person_search_outlined],
                <Object>['Motion detection', Icons.directions_walk_outlined],
                <Object>['Intrusion detection', Icons.shield_outlined],
                <Object>['Restricted area', Icons.door_front_door_outlined],
                <Object>['Suspicious activity', Icons.report_gmailerrorred_outlined],
              ];

              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: <Widget>[
                  for (final List<Object> capability in capabilities)
                    SizedBox(
                      width: width,
                      child: _CapabilityCard(
                        label: capability[0] as String,
                        icon: capability[1] as IconData,
                        ready: connected,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // ---------------------------------------------------------------
          // Backend connection
          // ---------------------------------------------------------------
           SectionHeader(title: tr('Python backend')),
          const SizedBox(height: 10),
          TerraCard(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    IconTile(
                      Icons.api,
                      size: 28,
                      iconSize: 14,
                      color: AppColors.lime,
                      background: AppColors.limeFaint,
                      radius: 9,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        connected
                            ? tr('Connected to ${_health!.model}')
                            : tr('Not connected'),
                        style: AppText.cardTitle.copyWith(fontSize: 12.5),
                      ),
                    ),
                    if (connected)
                      StatusDot(color: AppColors.online, size: 6),
                  ],
                ),
                const SizedBox(height: 11),
                TextField(
                  controller: _urlController,
                  style: AppText.bodyBright,
                  cursorColor: AppColors.lime,
                  keyboardType: TextInputType.url,
                  decoration: terraInputDecoration(
                    hint: tr('http://127.0.0.1:8000'),
                    icon: Icons.link,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _keyController,
                  style: AppText.bodyBright,
                  cursorColor: AppColors.lime,
                  obscureText: true,
                  decoration: terraInputDecoration(
                    hint: tr('API key (optional)'),
                    icon: Icons.key_outlined,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: LimeButton(
                        label: _checking ? tr('Checking...') : tr('Save and test'),
                        icon: Icons.wifi_tethering,
                        height: 40,
                        fontSize: 11.5,
                        onTap: _checking ? null : _connect,
                      ),
                    ),
                    if (connected) ...<Widget>[
                      const SizedBox(width: 8),
                      GhostButton(
                        label: tr('Forget'),
                        expanded: false,
                        height: 40,
                        fontSize: 11,
                        onTap: () {
                          setState(() {
                            _api = null;
                            _health = null;
                            _result = null;
                            _history = <AiDetectionRecord>[];
                          });
                        },
                      ),
                    ],
                  ],
                ),
                if (_connectionError != null) ...<Widget>[
                  const SizedBox(height: 9),
                  _ErrorNote(message: _connectionError!),
                ],
                if (connected) ...<Widget>[
                  const SizedBox(height: 9),
                  Text(
                    tr('${_health!.message}'
                    '${_health!.device.isEmpty ? '' : ' Device: ${_health!.device}.'}'),
                    style: AppText.micro.copyWith(
                      fontSize: 9.5,
                      color: AppColors.textMuted,
                      height: 1.45,
                    ),
                  ),
                ],
                const SizedBox(height: 11),
                Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 11),
                MonoText(
                  'Endpoint contract',
                  size: 8,
                  color: AppColors.textMuted,
                  letterSpacing: 0.7,
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    tr('GET  /health\n''POST /detect      multipart file=<image>, camera_id\n''GET  /detections  ?limit=50\n\n''detect -> {"model":"yolov8n.pt","inference_ms":42,\n''  "image_width":1280,"image_height":720,\n''  "detections":[{"label":"person","confidence":0.91,\n''  "box":[0.2,0.3,0.1,0.4]}]}'),
                    style: AppText.mono(size: 8.5, color: AppColors.textSecondary, letterSpacing: 0.2),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr('Boxes are normalised 0..1. The browser build needs CORS on ''the backend; desktop and mobile talk to it directly.'),
                  style: AppText.micro.copyWith(
                    fontSize: 9,
                    color: AppColors.textMuted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---------------------------------------------------------------
          // Test image
          // ---------------------------------------------------------------
           SectionHeader(title: tr('Test an image')),
          const SizedBox(height: 10),
          TerraCard(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (canPickFromDevice)
                  LimeButton(
                    label: tr('Choose image'),
                    icon: Icons.image_outlined,
                    height: 40,
                    fontSize: 11.5,
                    onTap: _pickImage,
                  )
                else ...<Widget>[
                  TextField(
                    controller: _pathController,
                    style: AppText.bodyBright,
                    cursorColor: AppColors.lime,
                    decoration: terraInputDecoration(
                      hint: tr('Local path, e.g. C:\\frames\\test.jpg'),
                      icon: Icons.folder_open_outlined,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LimeButton(
                    label: tr('Load image'),
                    icon: Icons.image_outlined,
                    height: 40,
                    fontSize: 11.5,
                    onTap: _loadFromPath,
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr('Nothing is uploaded until you press Run detection, and it ''only goes to the backend URL above.'),
                  style: AppText.micro.copyWith(
                    fontSize: 9,
                    color: AppColors.textMuted,
                    height: 1.45,
                  ),
                ),
                if (_image != null) ...<Widget>[
                  const SizedBox(height: 12),
                  _Preview(
                    image: _image!,
                    aspect: _imageAspect,
                    result: _result,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('${_image!.name} - ${(_image!.bytes.length / 1024).toStringAsFixed(0)} KB'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.micro.copyWith(
                      fontSize: 9.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceStrong,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: center.cameras.any(
                                (Camera camera) => camera.id == cameraId,
                              )
                                  ? cameraId
                                  : null,
                              isExpanded: true,
                              dropdownColor: AppColors.surfaceStrong,
                              style: AppText.bodyBright,
                              icon: Icon(
                                Icons.expand_more,
                                size: 16,
                                color: AppColors.textMuted,
                              ),
                              hint: Text(
                                tr('Camera source'),
                                style: AppText.small.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                              items: <DropdownMenuItem<String>>[
                                for (final Camera camera in center.cameras)
                                  DropdownMenuItem<String>(
                                    value: camera.id,
                                    child: Text(
                                      tr('${camera.id} - ${camera.name}'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.bodyBright.copyWith(
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                              ],
                              onChanged: (String? value) {
                                setState(() {
                                  _cameraId = value;
                                });
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LimeButton(
                    label: _detecting ? tr('Detecting...') : tr('Run detection'),
                    icon: Icons.play_circle_outline,
                    height: 42,
                    onTap: _detecting || !connected ? null : _runDetection,
                  ),
                  if (!connected) ...<Widget>[
                    const SizedBox(height: 7),
                    Text(
                      tr('Connect a backend to enable detection.'),
                      style: AppText.micro.copyWith(
                        fontSize: 9,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ],
                if (_detectError != null) ...<Widget>[
                  const SizedBox(height: 10),
                  _ErrorNote(message: _detectError!),
                ],
                if (_result != null) ...<Widget>[
                  const SizedBox(height: 12),
                  _ResultSummary(
                    result: _result!,
                    onRaise: (AiDetection detection) =>
                        _raiseIncident(detection, cameraId),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---------------------------------------------------------------
          // Detection history
          // ---------------------------------------------------------------
          SectionHeader(
            title: tr('Detection history'),
            actionLabel: connected ? tr('Load') : null,
            onAction: connected ? _loadHistory : null,
          ),
          const SizedBox(height: 10),
          TerraCard(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (_loadingHistory)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.lime,
                        ),
                      ),
                    ),
                  )
                else if (_historyError != null)
                  _ErrorNote(message: _historyError!)
                else if (_history.isNotEmpty)
                  Column(
                    children: <Widget>[
                      for (int i = 0; i < _history.length; i++)
                        _HistoryRow(
                          label: _history[i].label,
                          cameraId: _history[i].cameraId,
                          confidence: _history[i].confidence,
                          timeLabel: dateTimeLabel(_history[i].time),
                          live: true,
                          showDivider: i != _history.length - 1,
                        ),
                    ],
                  )
                else ...<Widget>[
                  Row(
                    children: <Widget>[
                      MonoText(
                        'Sample rows',
                        size: 8,
                        color: AppColors.warning,
                        letterSpacing: 0.7,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          tr('demo data, not from a model'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.micro.copyWith(
                            fontSize: 9,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (int i = 0; i < _sampleHistory.length; i++)
                    _HistoryRow(
                      label: _sampleHistory[i].label,
                      cameraId: _sampleHistory[i].cameraId,
                      confidence: _sampleHistory[i].confidence,
                      timeLabel: _sampleHistory[i].timeLabel,
                      live: false,
                      showDivider: i != _sampleHistory.length - 1,
                    ),
                  const SizedBox(height: 10),
                  Text(
                    tr('These rows are sample data. Connect a backend and press ''Load to replace them with real detections.'),
                    style: AppText.micro.copyWith(
                      fontSize: 9,
                      color: AppColors.textMuted,
                      height: 1.45,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
           DemoFooter(
            text: tr('AI detections require a Python backend. No model runs here.'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SAMPLE HISTORY
// ---------------------------------------------------------------------------

class _SampleDetection {
  const _SampleDetection({
    required this.label,
    required this.cameraId,
    required this.confidence,
    required this.timeLabel,
  });

  final String label;
  final String cameraId;
  final double confidence;
  final String timeLabel;
}

final List<_SampleDetection> _sampleHistory = <_SampleDetection>[
  _SampleDetection(
    label: tr('person'),
    cameraId: 'CAM-03',
    confidence: 0.94,
    timeLabel: '25 Nov 2026 - 06:12',
  ),
  _SampleDetection(
    label: tr('motion'),
    cameraId: 'CAM-07',
    confidence: 0.81,
    timeLabel: '25 Nov 2026 - 05:48',
  ),
  _SampleDetection(
    label: tr('vehicle'),
    cameraId: 'CAM-06',
    confidence: 0.76,
    timeLabel: '25 Nov 2026 - 04:03',
  ),
];

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.label,
    required this.cameraId,
    required this.confidence,
    required this.timeLabel,
    required this.live,
    required this.showDivider,
  });

  final String label;
  final String cameraId;
  final double confidence;
  final String timeLabel;
  final bool live;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final Widget row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: <Widget>[
          IconTile(
            Icons.center_focus_strong,
            size: 30,
            iconSize: 14,
            color: live ? AppColors.lime : AppColors.textMuted,
            background: AppColors.surfaceHigh,
            radius: 9,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        tr(label),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyBright.copyWith(fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 6),
                    TerraPill(
                      label: live ? tr('Live') : tr('Sample'),
                      color: live ? AppColors.online : AppColors.warning,
                      background: AppColors.surfaceHigh,
                      size: 7,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  tr('$cameraId - $timeLabel'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.micro.copyWith(
                    fontSize: 9,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            tr('${(confidence * 100).round()}%'),
            style: AppText.mono(
              size: 9.5,
              color: live ? AppColors.lime : AppColors.textMuted,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );

    if (!showDivider) {
      return row;
    }
    return Column(
      children: <Widget>[
        row,
        Divider(height: 1, color: AppColors.border),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// PREVIEW + RESULTS
// ---------------------------------------------------------------------------

class _Preview extends StatelessWidget {
  const _Preview({
    required this.image,
    required this.aspect,
    required this.result,
  });

  final PickedImage image;
  final double aspect;
  final AiDetectionResult? result;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: aspect <= 0 ? 16 / 9 : aspect,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = constraints.maxWidth;
            final double height = constraints.maxHeight;

            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Image.memory(
                  image.bytes,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (BuildContext context, Object error,
                      StackTrace? stackTrace) {
                    return Container(
                      color: AppColors.surfaceStrong,
                      alignment: Alignment.center,
                      child: Text(
                        tr('Preview unavailable for this file.'),
                        style: AppText.micro.copyWith(color: AppColors.textMuted),
                      ),
                    );
                  },
                ),
                if (result != null)
                  for (final AiDetection detection in result!.detections)
                    _box(detection, width, height),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _box(AiDetection detection, double width, double height) {
    final double rawWidth = detection.box.width * width;
    final double rawHeight = detection.box.height * height;
    final double boxWidth = math.min(width, math.max(18.0, rawWidth));
    final double boxHeight = math.min(height, math.max(18.0, rawHeight));

    return Positioned(
      left: detection.box.x * width,
      top: detection.box.y * height,
      width: boxWidth,
      height: boxHeight,
      child: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.lime, width: 1.4),
            borderRadius: BorderRadius.circular(4),
            color: AppColors.limeFaint,
          ),
          child: Align(
            alignment: Alignment.topLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              color: AppColors.darkScrim,
              child: Text(
                tr('${detection.label} ${detection.confidenceLabel}'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.mono(size: 7, color: AppColors.lime),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultSummary extends StatelessWidget {
  const _ResultSummary({required this.result, required this.onRaise});

  final AiDetectionResult result;
  final ValueChanged<AiDetection> onRaise;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            MonoText(
              '${result.detections.length} detections',
              size: 8.5,
              color: AppColors.lime,
              letterSpacing: 0.7,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                tr('${result.model} - ${result.inferenceMs} ms - '
                '${clockLabel(result.receivedAt)}'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.micro.copyWith(
                  fontSize: 9,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (result.detections.isEmpty)
          Text(
            tr('The model returned no objects for this frame.'),
            style: AppText.micro.copyWith(
              fontSize: 9.5,
              color: AppColors.textMuted,
            ),
          )
        else
          for (final AiDetection detection in result.detections)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceStrong,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            tr(detection.label),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.bodyBright.copyWith(fontSize: 12),
                          ),
                        ),
                        Text(
                          tr(detection.confidenceLabel),
                          style: AppText.mono(
                            size: 9.5,
                            color: AppColors.lime,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 3,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceHigh,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: detection.confidence,
                          child: Container(
                            height: 3,
                            decoration: BoxDecoration(
                              color: AppColors.lime,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tr(detection.box.summary),
                      style: AppText.micro.copyWith(
                        fontSize: 9,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 7),
                    IncidentAction(
                      label: tr('Raise incident'),
                      icon: Icons.add_alert_outlined,
                      color: AppColors.lime,
                      onTap: () => onRaise(detection),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// SMALL PIECES
// ---------------------------------------------------------------------------

class _CapabilityCard extends StatelessWidget {
  const _CapabilityCard({
    required this.label,
    required this.icon,
    required this.ready,
  });

  final String label;
  final IconData icon;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    return TerraCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconTile(
                icon,
                size: 26,
                iconSize: 13,
                color: ready ? AppColors.lime : AppColors.textSecondary,
                background: AppColors.surfaceHigh,
                radius: 8,
              ),
              const Spacer(),
              StatusDot(
                color: ready ? AppColors.online : AppColors.warning,
                size: 5,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            tr(label),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.cardTitle.copyWith(fontSize: 11.5),
          ),
          const SizedBox(height: 3),
          Text(
            ready ? tr('Backend ready') : tr('Needs backend'),
            style: AppText.micro.copyWith(
              fontSize: 8.5,
              color: ready ? AppColors.online : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.dangerFaint,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.danger.withAlpha(70)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.error_outline, size: 14, color: AppColors.danger),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              tr(message),
              style: AppText.micro.copyWith(
                fontSize: 9.5,
                color: AppColors.textPrimary,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
