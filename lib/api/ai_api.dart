import 'api_client.dart';
import 'dto.dart';

/// AI detection status and history.
///
/// Frame upload stays in `lib/services/ai_detection_api.dart`, which already
/// speaks multipart form-data. This service covers the JSON side: model health
/// and the stored detection history.
class AiApi {
  AiApi(this.client);

  final ApiClient client;

  Future<Map<String, dynamic>> health() async {
    final Object? response = await client.get('/ai/health');
    return response is Map<String, dynamic>
        ? response
        : <String, dynamic>{'status': 'unknown'};
  }

  Future<List<DetectionDto>> detections({int limit = 50}) async {
    final List<Map<String, dynamic>> items = asObjectList(
      await client.get(
        '/ai/detections',
        query: <String, String>{'limit': '$limit'},
      ),
    );
    return items.map(DetectionDto.fromJson).toList();
  }
}