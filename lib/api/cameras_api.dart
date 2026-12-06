import 'api_client.dart';
import 'dto.dart';

/// Camera inventory and status endpoints.
class CamerasApi {
  CamerasApi(this.client);

  final ApiClient client;

  Future<List<CameraDto>> list({
    String? search,
    String? status,
    String? floor,
    int limit = 100,
  }) async {
    final List<Map<String, dynamic>> items = asObjectList(
      await client.get(
        '/cameras',
        query: <String, String>{
          if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
          if (status != null && status.isNotEmpty) 'status': status,
          if (floor != null && floor.isNotEmpty) 'floor': floor,
          'limit': '$limit',
        },
      ),
    );
    return items.map(CameraDto.fromJson).toList();
  }

  Future<CameraDto> get(String cameraId) async {
    return CameraDto.fromJson(asObjectMap(await client.get('/cameras/$cameraId')));
  }

  Future<CameraStatusDto> latestStatus(String cameraId) async {
    return CameraStatusDto.fromJson(
      asObjectMap(await client.get('/cameras/$cameraId/status')),
    );
  }

  Future<CameraStatusDto> recordStatus(
    String cameraId, {
    required String status,
    int? latencyMs,
  }) async {
    return CameraStatusDto.fromJson(
      asObjectMap(await client.post(
        '/cameras/$cameraId/status',
        body: <String, Object?>{
          'status': status,
          if (latencyMs != null) 'latency_ms': latencyMs,
        },
      )),
    );
  }

  Future<CameraDto> updateCamera(
    String cameraId, {
    String? name,
    String? zone,
    String? floor,
    String? resolution,
  }) async {
    return CameraDto.fromJson(
      asObjectMap(await client.patch(
        '/cameras/$cameraId',
        body: <String, Object?>{
          if (name != null) 'name': name,
          if (zone != null) 'zone': zone,
          if (floor != null) 'floor': floor,
          if (resolution != null) 'resolution': resolution,
        },
      )),
    );
  }

}