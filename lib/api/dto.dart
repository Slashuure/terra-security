/// Response shapes shared by the prepared API services.
///
/// They mirror `backend/app/schemas.py`. The demo UI keeps using its local
/// models until a backend is connected, so these DTOs are the clean seam for
/// that migration instead of leaking raw JSON maps into widgets.
class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.user,
    this.expiresInSeconds = 0,
  });

  final String accessToken;
  final UserDto user;
  final int expiresInSeconds;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      accessToken: _str(json['access_token']),
      user: UserDto.fromJson(asObjectMap(json['user'])),
      expiresInSeconds: _int(json['expires_in']),
    );
  }
}

class UserDto {
  const UserDto({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.active,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final bool active;

  factory UserDto.fromJson(Map<String, dynamic> json) {
    return UserDto(
      id: _str(json['id']),
      name: _str(json['name'] ?? json['full_name']),
      email: _str(json['email']),
      role: _str(json['role'], 'viewer'),
      active: json['active'] == true,
    );
  }
}

class CameraDto {
  const CameraDto({
    required this.id,
    required this.name,
    required this.zone,
    required this.floor,
    required this.status,
    required this.resolution,
    this.lastFrameAt,
  });

  final String id;
  final String name;
  final String zone;
  final String floor;
  final String status;
  final String resolution;
  final DateTime? lastFrameAt;

  factory CameraDto.fromJson(Map<String, dynamic> json) {
    return CameraDto(
      id: _str(json['id']),
      name: _str(json['name']),
      zone: _str(json['zone']),
      floor: _str(json['floor']),
      status: _str(json['status'], 'offline'),
      resolution: _str(json['resolution'], '1080p'),
      lastFrameAt: _date(json['last_frame_at']),
    );
  }
}

class CameraStatusDto {
  const CameraStatusDto({
    required this.cameraId,
    required this.status,
    this.latencyMs,
    this.recordedAt,
  });

  final String cameraId;
  final String status;
  final int? latencyMs;
  final DateTime? recordedAt;

  factory CameraStatusDto.fromJson(Map<String, dynamic> json) {
    return CameraStatusDto(
      cameraId: _str(json['camera_id']),
      status: _str(json['status'], 'offline'),
      latencyMs: json['latency_ms'] is num
          ? (json['latency_ms'] as num).round()
          : null,
      recordedAt: _date(json['recorded_at']),
    );
  }
}

class AlertDto {
  const AlertDto({
    required this.id,
    required this.cameraId,
    required this.kind,
    required this.severity,
    required this.message,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String cameraId;
  final String kind;
  final String severity;
  final String message;
  final String status;
  final DateTime? createdAt;

  factory AlertDto.fromJson(Map<String, dynamic> json) {
    return AlertDto(
      id: _str(json['id']),
      cameraId: _str(json['camera_id']),
      kind: _str(json['kind']),
      severity: _str(json['severity'], 'medium'),
      message: _str(json['message']),
      status: _str(json['status'], 'open'),
      createdAt: _date(json['created_at']),
    );
  }
}

class IncidentDto {
  const IncidentDto({
    required this.id,
    required this.cameraId,
    required this.title,
    required this.category,
    required this.severity,
    required this.status,
    this.description = '',
    this.createdAt,
    this.resolvedAt,
  });

  final String id;
  final String cameraId;
  final String title;
  final String category;
  final String severity;
  final String status;
  final String description;
  final DateTime? createdAt;
  final DateTime? resolvedAt;

  factory IncidentDto.fromJson(Map<String, dynamic> json) {
    return IncidentDto(
      id: _str(json['id']),
      cameraId: _str(json['camera_id']),
      title: _str(json['title']),
      category: _str(json['category']),
      severity: _str(json['severity'], 'medium'),
      status: _str(json['status'], 'open'),
      description: _str(json['description']),
      createdAt: _date(json['created_at']),
      resolvedAt: _date(json['resolved_at']),
    );
  }
}

class MaintenanceDto {
  const MaintenanceDto({
    required this.id,
    required this.cameraId,
    required this.type,
    required this.description,
    required this.status,
    this.technician = '',
    this.technicianNotes = '',
    this.createdAt,
    this.completedAt,
  });

  final String id;
  final String cameraId;
  final String type;
  final String description;
  final String status;
  final String technician;
  final String technicianNotes;
  final DateTime? createdAt;
  final DateTime? completedAt;

  factory MaintenanceDto.fromJson(Map<String, dynamic> json) {
    return MaintenanceDto(
      id: _str(json['id']),
      cameraId: _str(json['camera_id']),
      type: _str(json['type']),
      description: _str(json['description']),
      status: _str(json['status'], 'pending'),
      technician: _str(json['technician']),
      technicianNotes: _str(json['technician_notes']),
      createdAt: _date(json['created_at']),
      completedAt: _date(json['completed_at']),
    );
  }
}

class DetectionDto {
  const DetectionDto({
    required this.id,
    required this.label,
    required this.confidence,
    this.cameraId = '',
    this.createdAt,
  });

  final String id;
  final String label;
  final double confidence;
  final String cameraId;
  final DateTime? createdAt;

  factory DetectionDto.fromJson(Map<String, dynamic> json) {
    return DetectionDto(
      id: _str(json['id']),
      label: _str(json['label']),
      confidence: _double(json['confidence']),
      cameraId: _str(json['camera_id']),
      createdAt: _date(json['created_at']),
    );
  }
}

class AnalyticsSummary {
  const AnalyticsSummary({
    required this.range,
    required this.incidentTotal,
    required this.resolvedTotal,
    required this.meanResolutionSeconds,
    required this.byDay,
    required this.byCategory,
    required this.topCameras,
    required this.uptimePercent,
  });

  final String range;
  final int incidentTotal;
  final int resolvedTotal;
  final int meanResolutionSeconds;
  final List<Map<String, Object?>> byDay;
  final Map<String, int> byCategory;
  final List<Map<String, Object?>> topCameras;
  final double uptimePercent;

  factory AnalyticsSummary.fromJson(Map<String, dynamic> json) {
    final Map<String, int> categories = <String, int>{};
    final Object? rawCategories = json['by_category'];
    if (rawCategories is Map) {
      rawCategories.forEach((Object? key, Object? value) {
        categories[key.toString()] = value is num ? value.round() : 0;
      });
    }

    return AnalyticsSummary(
      range: _str(json['range'], 'week'),
      incidentTotal: _int(json['incident_total']),
      resolvedTotal: _int(json['resolved_total']),
      meanResolutionSeconds: _int(json['mean_resolution_seconds']),
      byDay: _listOfMaps(json['by_day']),
      byCategory: categories,
      topCameras: _listOfMaps(json['top_cameras']),
      uptimePercent: _double(json['uptime_percent']),
    );
  }
}

String _str(Object? value, [String fallback = '']) {
  return value == null ? fallback : value.toString();
}

int _int(Object? value) => value is num ? value.round() : 0;

double _double(Object? value) => value is num ? value.toDouble() : 0;

DateTime? _date(Object? value) {
  if (value == null) {
    return null;
  }
  return DateTime.tryParse(value.toString());
}

/// Normalise a decoded JSON object for a DTO factory.
Map<String, dynamic> asObjectMap(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return value.map<String, dynamic>(
      (dynamic key, dynamic entry) =>
          MapEntry<String, dynamic>(key.toString(), entry),
    );
  }
  return <String, dynamic>{};
}

List<Map<String, Object?>> _listOfMaps(Object? value) {
  final List<Map<String, Object?>> result = <Map<String, Object?>>[];
  if (value is List) {
    for (final Object? item in value) {
      if (item is Map) {
        result.add(item.map<String, Object?>(
          (dynamic key, dynamic value) => MapEntry<String, Object?>(
            key.toString(),
            value as Object?,
          ),
        ));
      }
    }
  }
  return result;
}

/// Public helper for list endpoints. Accepts either a bare JSON array or an
/// envelope such as `{"items": [...]}` / `{"cameras": [...]}`.
List<Map<String, dynamic>> asObjectList(Object? value) {
  Object? raw = value;
  if (value is Map) {
    raw = value['items'] ?? value['data'];
    if (raw == null) {
      for (final Object? entry in value.values) {
        if (entry is List) {
          raw = entry;
          break;
        }
      }
    }
  }
  final List<Map<String, dynamic>> result = <Map<String, dynamic>>[];
  if (raw is List) {
    for (final Object? item in raw) {
      if (item is Map) {
        result.add(item.map<String, dynamic>(
          (dynamic key, dynamic entry) =>
              MapEntry<String, dynamic>(key.toString(), entry),
        ));
      }
    }
  }
  return result;
}