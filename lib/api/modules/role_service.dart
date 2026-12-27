import '../api_client.dart';

class RoleService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listRoles() async => await _client.get('/roles');
  Future<dynamic> createRole(Map<String, dynamic> data) async =>
      await _client.post('/roles', body: data);
  Future<dynamic> getRoleDetails(String roleId) async =>
      await _client.get('/roles/$roleId');
  Future<dynamic> updateRole(String roleId, Map<String, dynamic> data) async =>
      await _client.put('/roles/$roleId', body: data);
  Future<dynamic> deleteRole(String roleId) async =>
      await _client.delete('/roles/$roleId');
  Future<dynamic> listPermissions() async => await _client.get('/permissions');
  Future<dynamic> getRolePermissions(String roleId) async =>
      await _client.get('/roles/$roleId/permissions');
  Future<dynamic> assignPermissions(
    String roleId,
    List<String> permissions,
  ) async =>
      await _client.put(
        '/roles/$roleId/permissions',
        body: {'permissions': permissions},
      );
}
