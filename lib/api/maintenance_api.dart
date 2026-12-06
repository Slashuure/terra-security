import 'api_client.dart';
import 'dto.dart';

/// Maintenance requests, assignment and completion reports.
class MaintenanceApi {
  MaintenanceApi(this.client);

  final ApiClient client;

  Future<List<MaintenanceDto>> list({
    String? status,
    String? type,
    int limit = 100,
  }) async {
    final List<Map<String, dynamic>> items = asObjectList(
      await client.get(
        '/maintenance',
        query: <String, String>{
          if (status != null && status.isNotEmpty) 'status': status,
          if (type != null && type.isNotEmpty) 'type': type,
          'limit': '$limit',
        },
      ),
    );
    return items.map(MaintenanceDto.fromJson).toList();
  }

  Future<MaintenanceDto> create({
    required String cameraId,
    required String type,
    required String description,
    String technician = '',
  }) async {
    return MaintenanceDto.fromJson(
      asObjectMap(await client.post(
        '/maintenance',
        body: <String, String>{
          'camera_id': cameraId,
          'type': type,
          'description': description,
          'technician': technician,
        },
      )),
    );
  }

  Future<MaintenanceDto> updateStatus(
    String requestId,
    String status, {
    String technician = '',
    String notes = '',
  }) async {
    return MaintenanceDto.fromJson(
      asObjectMap(await client.patch(
        '/maintenance/$requestId/status',
        body: <String, String>{
          'status': status,
          'technician': technician,
          'technician_notes': notes,
        },
      )),
    );
  }

  Future<MaintenanceDto> addNotes(String requestId, String notes) async {
    return MaintenanceDto.fromJson(
      asObjectMap(await client.post(
        '/maintenance/$requestId/notes',
        body: <String, String>{'technician_notes': notes},
      )),
    );
  }

}