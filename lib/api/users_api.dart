import 'api_client.dart';
import 'dto.dart';

/// Admin-only user management.
class UsersApi {
  UsersApi(this.client);

  final ApiClient client;

  Future<List<UserDto>> list() async {
    final List<Map<String, dynamic>> items =
        asObjectList(await client.get('/users'));
    return items.map(UserDto.fromJson).toList();
  }

  Future<UserDto> updateRole(String userId, String role) async {
    final Object? response = await client.patch(
      '/users/$userId/role',
      body: <String, String>{'role': role},
    );
    return UserDto.fromJson(asObjectMap(response));
  }

  Future<UserDto> setActive(String userId, bool active) async {
    final Object? response = await client.patch(
      '/users/$userId/active',
      body: <String, bool>{'active': active},
    );
    return UserDto.fromJson(asObjectMap(response));
  }

}