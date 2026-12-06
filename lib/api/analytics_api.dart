import 'api_client.dart';
import 'dto.dart';

/// Aggregated analytics. The backend does the heavy lifting; the client asks
/// for one range at a time so the dashboard stays fast.
class AnalyticsApi {
  AnalyticsApi(this.client);

  final ApiClient client;

  Future<AnalyticsSummary> summary({String range = 'week'}) async {
    return AnalyticsSummary.fromJson(
      asObjectMap(await client.get(
        '/analytics/summary',
        query: <String, String>{'range': range},
      )),
    );
  }

  Future<List<Map<String, dynamic>>> cameras({String range = 'week'}) async {
    return asObjectList(await client.get(
      '/analytics/cameras',
      query: <String, String>{'range': range},
    ));
  }

  Future<Map<String, int>> categories({String range = 'week'}) async {
    final Object? response = await client.get(
      '/analytics/categories',
      query: <String, String>{'range': range},
    );
    final Map<String, int> result = <String, int>{};
    if (response is Map) {
      response.forEach((dynamic key, dynamic value) {
        result[key.toString()] = value is num ? value.round() : 0;
      });
    }
    return result;
  }

}