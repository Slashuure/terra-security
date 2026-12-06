import 'api_client.dart';
import 'dto.dart';

/// Alert queue operations. An alert becomes an incident once it is escalated.
class AlertsApi {
  AlertsApi(this.client);

  final ApiClient client;

  Future<List<AlertDto>> list({
    String? status,
    String? severity,
    String? cameraId,
    int limit = 100,
  }) async {
    final List<Map<String, dynamic>> items = asObjectList(
      await client.get(
        '/alerts',
        query: <String, String>{
          if (status != null && status.isNotEmpty) 'status': status,
          if (severity != null && severity.isNotEmpty) 'severity': severity,
          if (cameraId != null && cameraId.isNotEmpty) 'camera_id': cameraId,
          'limit': '$limit',
        },
      ),
    );
    return items.map(AlertDto.fromJson).toList();
  }

  Future<AlertDto> acknowledge(String alertId) async {
    return AlertDto.fromJson(
      asObjectMap(await client.post('/alerts/$alertId/acknowledge')),
    );
  }

  Future<AlertDto> create({
    required String cameraId,
    required String kind,
    required String severity,
    required String message,
  }) async {
    return AlertDto.fromJson(
      asObjectMap(await client.post(
        '/alerts',
        body: <String, String>{
          'camera_id': cameraId,
          'kind': kind,
          'severity': severity,
          'message': message,
        },
      )),
    );
  }

  Future<AlertDto> resolve(String alertId, {String notes = ''}) async {
    return AlertDto.fromJson(
      asObjectMap(await client.post(
        '/alerts/$alertId/resolve',
        body: <String, String>{'resolution_notes': notes},
      )),
    );
  }

}