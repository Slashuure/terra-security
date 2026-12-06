import 'api_client.dart';
import 'dto.dart';

/// Incident records created by operators or escalated from alerts.
class IncidentsApi {
  IncidentsApi(this.client);

  final ApiClient client;

  Future<List<IncidentDto>> list({
    String? status,
    String? severity,
    int limit = 100,
  }) async {
    final List<Map<String, dynamic>> items = asObjectList(
      await client.get(
        '/incidents',
        query: <String, String>{
          if (status != null && status.isNotEmpty) 'status': status,
          if (severity != null && severity.isNotEmpty) 'severity': severity,
          'limit': '$limit',
        },
      ),
    );
    return items.map(IncidentDto.fromJson).toList();
  }

  Future<IncidentDto> create({
    required String cameraId,
    required String title,
    required String category,
    required String severity,
    String description = '',
  }) async {
    return IncidentDto.fromJson(
      asObjectMap(await client.post(
        '/incidents',
        body: <String, String>{
          'camera_id': cameraId,
          'title': title,
          'category': category,
          'severity': severity,
          'description': description,
        },
      )),
    );
  }

  Future<IncidentDto> updateStatus(
    String incidentId,
    String status, {
    String notes = '',
  }) async {
    return IncidentDto.fromJson(
      asObjectMap(await client.patch(
        '/incidents/$incidentId/status',
        body: <String, String>{'status': status, 'notes': notes},
      )),
    );
  }

}