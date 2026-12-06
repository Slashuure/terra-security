import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';

/// ---------------------------------------------------------------------------
/// CUSTOM PAINTERS
/// ---------------------------------------------------------------------------
/// The app ships no image files and needs no network, so every "camera still"
/// and the site blueprint are drawn with canvas maths. That keeps the project
/// tiny, keeps FlutLab's asset handling out of the picture, and lets each
/// camera look genuinely different (lobby, corridor, parking, plant room...).
///
/// Replacing this with real frames later is easy: put an Image widget where
/// CameraSnapshot uses CustomPaint, and keep the timestamps/badges as they are.
/// ---------------------------------------------------------------------------

Rect _rect(Size size, double x, double y, double w, double h) {
  return Rect.fromLTWH(x * size.width, y * size.height, w * size.width, h * size.height);
}

Offset _at(Size size, double x, double y) {
  return Offset(x * size.width, y * size.height);
}

Paint _fill(Color color) {
  return Paint()..color = color;
}

Paint _line(Color color, double width) {
  return Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;
}

void _paintLabel(
  Canvas canvas,
  String text,
  Offset position, {
  double size = 7,
  Color color = const Color(0xFF8FA394),
  bool bold = false,
}) {
  final TextPainter painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'monospace',
        fontSize: size,
        color: color,
        letterSpacing: 0.5,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, position);
}

/// A simple human silhouette - enough to read as "someone is in frame".
void _paintPerson(
  Canvas canvas,
  Size size,
  double cx,
  double feetY,
  double heightFactor,
  Color color,
) {
  final double personHeight = size.height * heightFactor;
  final double width = personHeight * 0.34;
  final Offset feet = _at(size, cx, feetY);
  final Offset head = feet - Offset(0, personHeight * 0.86);

  canvas.drawCircle(head, personHeight * 0.105, _fill(color));
  final Path body = Path()
    ..moveTo(feet.dx - width * 0.46, feet.dy - personHeight * 0.72)
    ..lineTo(feet.dx + width * 0.46, feet.dy - personHeight * 0.72)
    ..lineTo(feet.dx + width * 0.72, feet.dy)
    ..lineTo(feet.dx - width * 0.72, feet.dy)
    ..close();
  canvas.drawPath(body, _fill(color));
}

/// ---------------------------------------------------------------------------
/// CAMERA STILL
/// ---------------------------------------------------------------------------

/// Draws one fake CCTV frame for a camera, plus its timecode.
class CameraScenePainter extends CustomPainter {
  const CameraScenePainter({required this.camera, required this.stamp});

  final Camera camera;
  final String stamp;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 2 || size.height < 2) {
      return;
    }

    _paintShell(canvas, size);

    switch (camera.kind) {
      case CameraKind.lobby:
        _paintLobby(canvas, size);
        break;
      case CameraKind.entrance:
        _paintEntrance(canvas, size);
        break;
      case CameraKind.corridor:
        _paintCorridor(canvas, size);
        break;
      case CameraKind.elevator:
        _paintElevator(canvas, size);
        break;
      case CameraKind.parking:
        _paintParking(canvas, size);
        break;
      case CameraKind.service:
        _paintService(canvas, size);
        break;
      case CameraKind.leisure:
        _paintLeisure(canvas, size);
        break;
      case CameraKind.restaurant:
        _paintRestaurant(canvas, size);
        break;
      case CameraKind.meeting:
        _paintMeeting(canvas, size);
        break;
      case CameraKind.suite:
        _paintSuite(canvas, size);
        break;
      case CameraKind.rooftop:
        _paintRooftop(canvas, size);
        break;
      case CameraKind.plant:
        _paintPlant(canvas, size);
        break;
    }

    _paintGrain(canvas, size);
    _paintStamp(canvas, size);
  }

  /// Room shell: back wall, window glow, floor with perspective lines.
  void _paintShell(Canvas canvas, Size size) {
    final Rect full = Offset.zero & size;
    canvas.drawRect(
      full,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFF1B2B21), Color(0xFF122017), Color(0xFF0A130F)],
          stops: <double>[0, 0.55, 1],
        ).createShader(full),
    );

    // Back wall
    canvas.drawRect(_rect(size, 0, 0.14, 1, 0.46), _fill(const Color(0xFF1E3126)));

    // Soft light wash from the left
    canvas.drawRect(
      _rect(size, 0, 0.14, 0.34, 0.46),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[Color(0x1AE4F9BC), Color(0x00E4F9BC)],
        ).createShader(_rect(size, 0, 0.14, 0.34, 0.46)),
    );

    // Floor
    final Rect floor = Rect.fromLTWH(0, size.height * 0.60, size.width, size.height * 0.40);
    canvas.drawRect(
      floor,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFF26392C), Color(0xFF0C1611)],
        ).createShader(floor),
    );

    // Floor grid lines converging slightly for depth
    final Paint grid = _line(const Color(0x14E4F9BC), 0.8);
    for (double y = 0.66; y < 1.0; y += 0.09) {
      canvas.drawLine(_at(size, 0, y), _at(size, 1, y), grid);
    }
    for (double x = 0.08; x < 1.0; x += 0.14) {
      canvas.drawLine(_at(size, x, 0.60), _at(size, x + (x - 0.5) * 0.10, 1), grid);
    }
  }

  void _paintLobby(Canvas canvas, Size size) {
    // Reception desk
    canvas.drawRRect(
      RRect.fromRectAndRadius(_rect(size, 0.52, 0.56, 0.36, 0.16), const Radius.circular(3)),
      _fill(const Color(0xFF2C4433)),
    );
    canvas.drawRect(_rect(size, 0.52, 0.56, 0.36, 0.02), _fill(const Color(0xFF3C5A42)));

    // Screen on the desk
    canvas.drawRect(_rect(size, 0.60, 0.48, 0.05, 0.07), _fill(const Color(0xFF486B52)));

    // Sofas
    canvas.drawRRect(
      RRect.fromRectAndRadius(_rect(size, 0.06, 0.63, 0.20, 0.09), const Radius.circular(4)),
      _fill(const Color(0xFF26402F)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(_rect(size, 0.30, 0.63, 0.16, 0.09), const Radius.circular(4)),
      _fill(const Color(0xFF26402F)),
    );

    // Planter
    canvas.drawRect(_rect(size, 0.90, 0.60, 0.05, 0.09), _fill(const Color(0xFF23382A)));
    canvas.drawCircle(_at(size, 0.925, 0.57), size.height * 0.06, _fill(const Color(0xFF2F5C3C)));

    // A person walking through
    _paintPerson(canvas, size, 0.34, 0.90, 0.42, const Color(0xCC0A130E));
    _paintPerson(canvas, size, 0.40, 0.86, 0.36, const Color(0x99101C14));

    // Ceiling lights
    canvas.drawRect(_rect(size, 0.16, 0.16, 0.20, 0.02), _fill(const Color(0x4DE4F9BC)));
    canvas.drawRect(_rect(size, 0.62, 0.16, 0.20, 0.02), _fill(const Color(0x33E4F9BC)));
  }

  void _paintEntrance(Canvas canvas, Size size) {
    // Door frame
    canvas.drawRect(_rect(size, 0.32, 0.20, 0.36, 0.44), _fill(const Color(0xFF16241B)));
    canvas.drawRect(_rect(size, 0.345, 0.225, 0.15, 0.40), _fill(const Color(0xFF2A4A36)));
    canvas.drawRect(_rect(size, 0.515, 0.225, 0.15, 0.40), _fill(const Color(0xFF2A4A36)));

    // Daylight behind the glass
    canvas.drawRect(
      _rect(size, 0.345, 0.225, 0.32, 0.40),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0x408DCE9C), Color(0x1A5E9970)],
        ).createShader(_rect(size, 0.345, 0.225, 0.32, 0.40)),
    );

    // Handle bars
    canvas.drawLine(_at(size, 0.49, 0.32), _at(size, 0.49, 0.52), _line(const Color(0xFFB9D8BE), 1.4));
    canvas.drawLine(_at(size, 0.52, 0.32), _at(size, 0.52, 0.52), _line(const Color(0xFFB9D8BE), 1.4));

    // Floor mat
    canvas.drawRect(_rect(size, 0.30, 0.70, 0.40, 0.10), _fill(const Color(0xFF1D3124)));

    // Turnstiles
    canvas.drawRect(_rect(size, 0.10, 0.60, 0.16, 0.10), _fill(const Color(0xFF24392B)));
    canvas.drawRect(_rect(size, 0.74, 0.60, 0.16, 0.10), _fill(const Color(0xFF24392B)));

    _paintPerson(canvas, size, 0.50, 0.82, 0.34, const Color(0xCC08100C));
  }

  void _paintCorridor(Canvas canvas, Size size) {
    // Perspective walls
    final Path left = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.30, size.height * 0.22)
      ..lineTo(size.width * 0.30, size.height * 0.78)
      ..lineTo(0, size.height);
    canvas.drawPath(left, _fill(const Color(0xFF17271D)));

    final Path right = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.70, size.height * 0.22)
      ..lineTo(size.width * 0.70, size.height * 0.78)
      ..lineTo(size.width, size.height);
    canvas.drawPath(right, _fill(const Color(0xFF101C15)));

    // Far door
    canvas.drawRect(_rect(size, 0.42, 0.36, 0.16, 0.28), _fill(const Color(0xFF2B4534)));

    // Ceiling lights receding
    for (int i = 0; i < 4; i++) {
      final double t = i / 4.0;
      final double w = 0.20 - t * 0.13;
      final double x = 0.50 - w / 2;
      final double y = 0.06 + t * 0.16;
      canvas.drawRect(_rect(size, x, y, w, 0.012), _fill(Color(0x4DE4F9BC).withAlpha(120 - i * 24)));
    }

    // Side doors
    canvas.drawRect(_rect(size, 0.13, 0.44, 0.09, 0.20), _fill(const Color(0xFF22392A)));
    canvas.drawRect(_rect(size, 0.78, 0.44, 0.09, 0.20), _fill(const Color(0xFF1B2E22)));

    _paintPerson(canvas, size, 0.55, 0.88, 0.40, const Color(0xCC0A130E));
  }

  void _paintElevator(Canvas canvas, Size size) {
    // Three lift doors
    for (int i = 0; i < 3; i++) {
      final double x = 0.14 + i * 0.26;
      canvas.drawRect(_rect(size, x, 0.24, 0.18, 0.44), _fill(const Color(0xFF2A4233)));
      canvas.drawRect(_rect(size, x + 0.085, 0.24, 0.006, 0.44), _fill(const Color(0xFF16241B)));
    }

    // Call panel
    canvas.drawRect(_rect(size, 0.94, 0.44, 0.04, 0.10), _fill(const Color(0xFF3C5A42)));

    // Floor indicator
    canvas.drawRect(_rect(size, 0.14, 0.16, 0.10, 0.05), _fill(const Color(0xFF0E1A13)));
    _paintLabel(canvas, 'G', _at(size, 0.175, 0.175), size: size.height * 0.045, color: AppColors.lime);

    // Floor reflection
    canvas.drawRect(
      _rect(size, 0.10, 0.68, 0.80, 0.22),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0x332C4433), Color(0x00000000)],
        ).createShader(_rect(size, 0.10, 0.68, 0.80, 0.22)),
    );

    _paintPerson(canvas, size, 0.68, 0.90, 0.38, const Color(0xCC08100C));
  }

  void _paintParking(Canvas canvas, Size size) {
    // Ceiling
    canvas.drawRect(_rect(size, 0, 0, 1, 0.18), _fill(const Color(0xFF16241B)));

    // Pillars
    canvas.drawRect(_rect(size, 0.06, 0.24, 0.10, 0.42), _fill(const Color(0xFF24382A)));
    canvas.drawRect(_rect(size, 0.84, 0.24, 0.10, 0.42), _fill(const Color(0xFF1D2F23)));

    // Bay markings
    final Paint bay = _line(const Color(0x338FCBA0), 1.2);
    canvas.drawLine(_at(size, 0.26, 0.98), _at(size, 0.34, 0.62), bay);
    canvas.drawLine(_at(size, 0.66, 0.98), _at(size, 0.60, 0.62), bay);

    // Two cars
    canvas.drawRRect(
      RRect.fromRectAndRadius(_rect(size, 0.36, 0.52, 0.18, 0.14), const Radius.circular(5)),
      _fill(const Color(0xFF33513D)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(_rect(size, 0.58, 0.50, 0.20, 0.16), const Radius.circular(5)),
      _fill(const Color(0xFF25402F)),
    );
    canvas.drawRect(_rect(size, 0.40, 0.50, 0.10, 0.03), _fill(const Color(0xFF3E6350)));
    canvas.drawRect(_rect(size, 0.62, 0.48, 0.12, 0.03), _fill(const Color(0xFF31513D)));

    // Hanging strip lights
    for (int i = 0; i < 3; i++) {
      canvas.drawRect(_rect(size, 0.22 + i * 0.24, 0.10, 0.12, 0.012), _fill(Color(0x4DE4F9BC).withAlpha(90 - i * 20)));
    }

    _paintPerson(canvas, size, 0.30, 0.92, 0.34, const Color(0xCC08100C));
  }

  void _paintService(Canvas canvas, Size size) {
    // Roller shutter
    canvas.drawRect(_rect(size, 0.30, 0.18, 0.40, 0.40), _fill(const Color(0xFF1C2E23)));
    for (double y = 0.19; y < 0.57; y += 0.035) {
      canvas.drawLine(_at(size, 0.31, y), _at(size, 0.69, y), _line(const Color(0x1AE4F9BC), 1));
    }

    // Crates and bins
    canvas.drawRect(_rect(size, 0.08, 0.56, 0.12, 0.12), _fill(const Color(0xFF2D4534)));
    canvas.drawRect(_rect(size, 0.22, 0.60, 0.10, 0.08), _fill(const Color(0xFF26402F)));
    canvas.drawRect(_rect(size, 0.76, 0.54, 0.14, 0.14), _fill(const Color(0xFF2D4534)));

    // Hose reel
    canvas.drawCircle(_at(size, 0.86, 0.34), size.height * 0.06, _fill(const Color(0xFF33513D)));

    // Warning stripes on the floor
    canvas.drawRect(_rect(size, 0.0, 0.74, 1.0, 0.02), _fill(const Color(0x33F2C14B)));

    _paintPerson(canvas, size, 0.62, 0.90, 0.36, const Color(0xCC08100C));
  }

  void _paintLeisure(Canvas canvas, Size size) {
    // Pool band
    canvas.drawRect(
      _rect(size, 0, 0.62, 1.0, 0.16),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFF2F6B58), Color(0xFF17362D)],
        ).createShader(_rect(size, 0, 0.62, 1.0, 0.16)),
    );

    // Water ripples
    for (double y = 0.65; y < 0.77; y += 0.03) {
      canvas.drawLine(_at(size, 0.05, y), _at(size, 0.95, y), _line(const Color(0x33BCEBD8), 0.8));
    }

    // Treadmills
    canvas.drawRect(_rect(size, 0.08, 0.44, 0.22, 0.16), _fill(const Color(0xFF2A4433)));
    canvas.drawRect(_rect(size, 0.10, 0.38, 0.02, 0.10), _line(const Color(0xFF4A6E52), 1.5));
    canvas.drawRect(_rect(size, 0.36, 0.46, 0.18, 0.14), _fill(const Color(0xFF243A2C)));

    // Mirror wall
    canvas.drawRect(_rect(size, 0.62, 0.22, 0.30, 0.36), _fill(const Color(0xFF1E3428)));
    canvas.drawRect(_rect(size, 0.62, 0.22, 0.30, 0.36), _line(const Color(0x2AE4F9BC), 1));

    _paintPerson(canvas, size, 0.20, 0.86, 0.34, const Color(0xCC08100C));
  }

  void _paintRestaurant(Canvas canvas, Size size) {
    // Pendant lamps
    for (int i = 0; i < 3; i++) {
      final double x = 0.22 + i * 0.28;
      canvas.drawLine(_at(size, x, 0), _at(size, x, 0.16), _line(const Color(0x59E4F9BC), 0.8));
      canvas.drawCircle(_at(size, x, 0.185), size.height * 0.035, _fill(const Color(0x66F2C14B)));
    }

    // Tables with chairs
    for (int i = 0; i < 2; i++) {
      final double x = 0.14 + i * 0.34;
      canvas.drawOval(_rect(size, x, 0.56, 0.20, 0.06), _fill(const Color(0xFF35523D)));
      canvas.drawRect(_rect(size, x + 0.09, 0.60, 0.012, 0.12), _fill(const Color(0xFF243A2C)));
      canvas.drawRRect(
        RRect.fromRectAndRadius(_rect(size, x + 0.00, 0.64, 0.05, 0.07), const Radius.circular(3)),
        _fill(const Color(0xFF21362A)),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(_rect(size, x + 0.15, 0.64, 0.05, 0.07), const Radius.circular(3)),
        _fill(const Color(0xFF21362A)),
      );
    }

    // Terrace opening
    canvas.drawRect(_rect(size, 0.62, 0.20, 0.30, 0.30), _fill(const Color(0xFF25422F)));
    _paintPerson(canvas, size, 0.76, 0.80, 0.30, const Color(0xCC08100C));
  }

  void _paintMeeting(Canvas canvas, Size size) {
    // Screen
    canvas.drawRect(_rect(size, 0.30, 0.20, 0.40, 0.22), _fill(const Color(0xFF0F1D15)));
    canvas.drawRect(_rect(size, 0.30, 0.20, 0.40, 0.22), _line(const Color(0x2AE4F9BC), 1));
    canvas.drawRect(_rect(size, 0.34, 0.24, 0.20, 0.03), _fill(const Color(0x33C9F95C)));
    canvas.drawRect(_rect(size, 0.34, 0.29, 0.28, 0.02), _fill(const Color(0x1AE4F9BC)));

    // Table
    canvas.drawRRect(
      RRect.fromRectAndRadius(_rect(size, 0.14, 0.60, 0.72, 0.10), const Radius.circular(4)),
      _fill(const Color(0xFF33513D)),
    );

    // Chairs
    for (int i = 0; i < 4; i++) {
      final double x = 0.18 + i * 0.17;
      canvas.drawRRect(
        RRect.fromRectAndRadius(_rect(size, x, 0.70, 0.09, 0.08), const Radius.circular(3)),
        _fill(const Color(0xFF22382A)),
      );
    }

    // Two people seated
    _paintPerson(canvas, size, 0.30, 0.72, 0.24, const Color(0xCC08100C));
    _paintPerson(canvas, size, 0.68, 0.72, 0.22, const Color(0x99101C14));
  }

  void _paintSuite(Canvas canvas, Size size) {
    // Window with city glow
    canvas.drawRect(_rect(size, 0.56, 0.20, 0.30, 0.32), _fill(const Color(0xFF1A3024)));
    canvas.drawRect(
      _rect(size, 0.56, 0.20, 0.30, 0.32),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0x33F2C14B), Color(0x0D2F6B58)],
        ).createShader(_rect(size, 0.56, 0.20, 0.30, 0.32)),
    );

    // Bed
    canvas.drawRRect(
      RRect.fromRectAndRadius(_rect(size, 0.06, 0.54, 0.40, 0.22), const Radius.circular(4)),
      _fill(const Color(0xFF2C4534)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(_rect(size, 0.08, 0.50, 0.14, 0.07), const Radius.circular(3)),
      _fill(const Color(0xFF3A5744)),
    );

    // Lamp
    canvas.drawCircle(_at(size, 0.90, 0.40), size.height * 0.05, _fill(const Color(0x66F2C14B)));

    _paintPerson(canvas, size, 0.36, 0.92, 0.32, const Color(0xB308100C));
  }

  void _paintRooftop(Canvas canvas, Size size) {
    // Sky
    canvas.drawRect(
      _rect(size, 0, 0, 1, 0.58),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFF0E1E24), Color(0xFF20323C)],
        ).createShader(_rect(size, 0, 0, 1, 0.58)),
    );

    // City silhouettes
    for (int i = 0; i < 7; i++) {
      final double x = 0.02 + i * 0.14;
      final double h = 0.18 + (i % 3) * 0.08;
      canvas.drawRect(_rect(size, x, 0.58 - h, 0.10, h), _fill(const Color(0xFF122028)));
    }

    // Railing
    canvas.drawLine(_at(size, 0, 0.62), _at(size, 1, 0.62), _line(const Color(0x59A8C4B0), 1.4));
    for (double x = 0.04; x < 1; x += 0.08) {
      canvas.drawLine(_at(size, x, 0.62), _at(size, x, 0.70), _line(const Color(0x33A8C4B0), 0.9));
    }

    // Vents and antenna
    canvas.drawRect(_rect(size, 0.12, 0.72, 0.16, 0.06), _fill(const Color(0xFF2A4433)));
    canvas.drawRect(_rect(size, 0.70, 0.74, 0.14, 0.05), _fill(const Color(0xFF24382A)));
    canvas.drawLine(_at(size, 0.86, 0.76), _at(size, 0.86, 0.52), _line(const Color(0xFF6C8F76), 1.2));
  }

  void _paintPlant(Canvas canvas, Size size) {
    // Boilers
    canvas.drawRect(_rect(size, 0.14, 0.42, 0.20, 0.34), _fill(const Color(0xFF2A4233)));
    canvas.drawRect(_rect(size, 0.40, 0.46, 0.16, 0.30), _fill(const Color(0xFF243A2C)));

    // Pipes along the ceiling
    final Paint pipe = _line(const Color(0xFF3C5A42), 2);
    canvas.drawLine(_at(size, 0.06, 0.24), _at(size, 0.94, 0.24), pipe);
    canvas.drawLine(_at(size, 0.06, 0.30), _at(size, 0.94, 0.30), _line(const Color(0xFF31503A), 1.2));
    for (double x = 0.18; x < 1; x += 0.22) {
      canvas.drawLine(_at(size, x, 0.24), _at(size, x, 0.30), _line(const Color(0xFF3C5A42), 1.4));
    }

    // Gauges
    canvas.drawCircle(_at(size, 0.62, 0.46), size.height * 0.04, _fill(const Color(0xFF14251B)));
    canvas.drawCircle(_at(size, 0.62, 0.46), size.height * 0.04, _line(const Color(0xFF6C8F76), 1));
    canvas.drawCircle(_at(size, 0.72, 0.46), size.height * 0.03, _fill(const Color(0xFF14251B)));

    // Fire glow - this is the room with the smoke alert
    canvas.drawCircle(
      _at(size, 0.50, 0.62),
      size.height * 0.30,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[Color(0x40F2685C), Color(0x00F2685C)],
        ).createShader(
          Rect.fromCircle(center: _at(size, 0.50, 0.62), radius: size.height * 0.30),
        ),
    );

    // Floor grates
    for (double y = 0.78; y < 1.0; y += 0.05) {
      canvas.drawLine(_at(size, 0.10, y), _at(size, 0.90, y), _line(const Color(0x1AF2685C), 0.8));
    }
  }

  /// Scanlines + vignette so it reads as footage rather than a flat drawing.
  void _paintGrain(Canvas canvas, Size size) {
    final Paint scan = _line(const Color(0x0DFFFFFF), 1);
    for (double y = 0; y < 1; y += 0.045) {
      canvas.drawLine(_at(size, 0, y), _at(size, 1, y), scan);
    }

    final Rect full = Offset.zero & size;
    canvas.drawRect(
      full,
      Paint()
        ..shader = const RadialGradient(
          radius: 0.85,
          colors: <Color>[Color(0x00000000), Color(0x66000000)],
          stops: <double>[0.55, 1],
        ).createShader(full),
    );
  }

  /// The burnt-in timecode that makes a still look like a real capture.
  void _paintStamp(Canvas canvas, Size size) {
    _paintLabel(
      canvas,
      stamp,
      _at(size, 0.03, 0.90),
      size: size.height * 0.048,
      color: const Color(0xCCE4F9BC),
    );
  }

  @override
  bool shouldRepaint(covariant CameraScenePainter oldDelegate) {
    return oldDelegate.camera.id != camera.id ||
        oldDelegate.camera.lastCapture != camera.lastCapture ||
        oldDelegate.stamp != stamp;
  }
}

/// ---------------------------------------------------------------------------
/// SITE BLUEPRINT
/// ---------------------------------------------------------------------------

/// Draws one schematic floor plan: rooms, a faint survey grid, and one marker
/// per camera. Markers come from [FloorPlan.markers], so a room can hold more
/// than one camera and every marker has its own tap target.
class BlueprintPainter extends CustomPainter {
  const BlueprintPainter({
    required this.plan,
    required this.dotColors,
    this.selectedCameraId,
    this.incidentColors = const <String, Color>{},
    this.criticalCameraIds = const <String>{},
  });

  final FloorPlan plan;

  /// Camera id -> marker colour (green online, amber stale/service, grey off).
  final Map<String, Color> dotColors;

  final String? selectedCameraId;

  /// Camera id -> severity colour of the active emergency it raised. The ring
  /// is drawn on that camera's own marker, so emergency locations come from
  /// the real camera positions instead of invented coordinates.
  final Map<String, Color> incidentColors;

  /// Cameras with an open CRITICAL incident: drawn with a wider, brighter ring.
  final Set<String> criticalCameraIds;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 4 || size.height < 4) {
      return;
    }

    // Survey grid
    final Paint grid = _line(const Color(0x0DFFFFFF), 0.8);
    for (double x = 0; x <= 1.0; x += 0.1) {
      canvas.drawLine(_at(size, x, 0), _at(size, x, 1), grid);
    }
    for (double y = 0; y <= 1.0; y += 0.1) {
      canvas.drawLine(_at(size, 0, y), _at(size, 1, y), grid);
    }

    for (final BlueprintRoom room in plan.rooms) {
      final Rect rect = _rect(size, room.x, room.y, room.w, room.h);
      final RRect rounded =
          RRect.fromRectAndRadius(rect, const Radius.circular(5));

      canvas.drawRRect(rounded, _fill(const Color(0x0AFFFFFF)));
      canvas.drawRRect(rounded, _line(const Color(0x1FFFFFFF), 1));

      _paintLabel(
        canvas,
        room.label.toUpperCase(),
        Offset(rect.left + 6, rect.top + 5),
        size: 6.5,
        color: const Color(0x809CA99D),
        bold: true,
      );
    }

    // Emergency rings sit under the camera dots.
    for (final MapMarker marker in plan.markers) {
      final Color? tone = incidentColors[marker.cameraId];
      if (tone == null) {
        continue;
      }
      final Offset ring = _at(size, marker.x, marker.y);
      final bool critical = criticalCameraIds.contains(marker.cameraId);
      final double radius = critical ? 13 : 10;
      canvas.drawCircle(ring, radius, _fill(tone.withAlpha(critical ? 58 : 32)));
      canvas.drawCircle(ring, radius, _line(tone.withAlpha(220), critical ? 1.6 : 1.1));
      if (critical) {
        canvas.drawCircle(ring, radius + 4, _line(tone.withAlpha(110), 1));
      }
    }

    for (final MapMarker marker in plan.markers) {
      final Color color = dotColors[marker.cameraId] ?? AppColors.online;
      final Offset dot = _at(size, marker.x, marker.y);
      final bool selected = selectedCameraId == marker.cameraId;

      if (selected) {
        canvas.drawCircle(dot, 15, _fill(color.withAlpha(36)));
        canvas.drawCircle(dot, 10, _line(color, 1.3));
      }

      canvas.drawCircle(dot, 5.4, _fill(const Color(0xCC0A130E)));
      canvas.drawCircle(dot, 4.2, _fill(color));

      final String label = marker.cameraId.replaceFirst('CAM-', '');
      final bool flip = dot.dx > size.width - 26;
      _paintLabel(
        canvas,
        label,
        Offset(flip ? dot.dx - 20 : dot.dx + 8, dot.dy - 4),
        size: 6.5,
        color: selected ? AppColors.onImage : const Color(0xB39CA99D),
        bold: selected,
      );
    }
  }

  @override
  bool shouldRepaint(covariant BlueprintPainter oldDelegate) {
    if (oldDelegate.plan.floor != plan.floor ||
        oldDelegate.selectedCameraId != selectedCameraId ||
        oldDelegate.dotColors.length != dotColors.length ||
        oldDelegate.incidentColors.length != incidentColors.length ||
        oldDelegate.criticalCameraIds.length != criticalCameraIds.length) {
      return true;
    }
    for (final MapMarker marker in plan.markers) {
      if (oldDelegate.incidentColors[marker.cameraId] !=
          incidentColors[marker.cameraId]) {
        return true;
      }
    }
    for (final MapMarker marker in plan.markers) {
      if (oldDelegate.dotColors[marker.cameraId] !=
          dotColors[marker.cameraId]) {
        return true;
      }
    }
    return false;
  }
}

/// Turns a camera's status into the colour of its map dot. The floor plan is
/// always dark artwork, even in light mode, so these stay on the bright
/// side of the palette instead of following `AppColors.online`/`warning`.
Color cameraDotColor(CameraStatus status, CameraFreshness freshness) {
  if (status == CameraStatus.maintenance) {
    return const Color(0xFFF2994A);
  }
  if (status == CameraStatus.offline) {
    return const Color(0xFF8A968C);
  }
  if (freshness == CameraFreshness.fresh) {
    return const Color(0xFF7BE38B);
  }
  if (freshness == CameraFreshness.stale) {
    return const Color(0xFFF2C14B);
  }
  return const Color(0xFF8A968C);
}

/// Unused helper kept small and public so the maths is easy to tweak later.
double clamp01(double value) {
  if (value < 0) {
    return 0;
  }
  if (value > 1) {
    return 1;
  }
  return value;
}

/// Keeps `dart:math` imported for callers that extend this painter.
double degToRad(double degrees) {
  return degrees * math.pi / 180;
}
