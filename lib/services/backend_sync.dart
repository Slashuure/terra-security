import '../api/api_client.dart';
import '../models.dart';

import '../i18n.dart';
/// Mirrors the app's incident log to the FastAPI backend.
///
/// The backend upserts by `client_id` and replaces each incident's timeline, so
/// re-sending the whole log is safe and never duplicates a record. Failures are
/// reported to the caller, which keeps the device copy and tells the operator
/// that the server copy is behind instead of pretending they match.
class BackendSync {
  BackendSync(this.client, {this.maxPerRequest = 200});

  final ApiClient client;
  final int maxPerRequest;

  Future<int> pushIncidents(List<AlertEvent> incidents) async {
    if (incidents.isEmpty) {
      return 0;
    }
    int sent = 0;
    for (int start = 0; start < incidents.length; start += maxPerRequest) {
      final int end = (start + maxPerRequest) > incidents.length
          ? incidents.length
          : start + maxPerRequest;
      final List<Map<String, Object?>> batch = <Map<String, Object?>>[
        for (final AlertEvent incident in incidents.sublist(start, end))
          incidentJson(incident),
      ];
      await client.post(
        '/incidents/sync',
        body: <String, Object?>{'incidents': batch},
      );
      sent += batch.length;
    }
    return sent;
  }

  Future<Map<String, dynamic>> pushStatus() async {
    final Object? response = await client.get('/notifications/push/status');
    if (response is Map<String, dynamic>) {
      return response;
    }
    throw const BackendSyncException('The push status response was not JSON.');
  }

  Future<Map<String, dynamic>> sendTestPush() async {
    final Object? response = await client.post('/notifications/test');
    if (response is Map<String, dynamic>) {
      return response;
    }
    throw const BackendSyncException('The push test response was not JSON.');
  }

  static String statusValue(IncidentStatus status) {
    switch (status) {
      case IncidentStatus.open:
        return tr('open');
      case IncidentStatus.acknowledged:
        return tr('acknowledged');
      case IncidentStatus.inProgress:
        return tr('in_progress');
      case IncidentStatus.resolved:
        return tr('resolved');
    }
  }

  static Map<String, Object?> incidentJson(AlertEvent incident) {
    return <String, Object?>{
      'client_id': incident.id,
      'camera_id': incident.cameraId,
      'camera_name': incident.cameraName,
      'zone': incident.zone,
      'floor': incident.floor,
      'title': incident.message,
      'category': incident.emergencyCategory.name,
      'severity': incident.severity.name,
      'status': statusValue(incident.status),
      'description': incident.message,
      'assigned_to': incident.assignedTo,
      'resolution_notes': incident.resolutionNotes,
      'created_at': incident.time.toUtc().toIso8601String(),
      'acknowledged_at':
          incident.acknowledgedAt?.toUtc().toIso8601String(),
      'updated_at': incident.updatedAt?.toUtc().toIso8601String(),
      'resolved_at': incident.resolvedAt?.toUtc().toIso8601String(),
      'events': <Map<String, Object?>>[
        for (final IncidentUpdate update in incident.history)
          <String, Object?>{
            'at': update.time.toUtc().toIso8601String(),
            'action': update.action,
            'detail': update.detail,
            'actor': update.actor,
            'status': update.status == null
                ? statusValue(incident.status)
                : statusValue(update.status!),
          },
      ],
    };
  }
}

class BackendSyncException implements Exception {
  const BackendSyncException(this.message);

  final String message;

  @override
  String toString() => message;
}
