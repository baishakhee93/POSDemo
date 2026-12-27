import '../api_client.dart';

class UserService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listUsers() async => await _client.get('/users');
  Future<dynamic> createUser(Map<String, dynamic> data) async =>
      await _client.post('/users', body: data);
  Future<dynamic> getUserDetails(String userId) async =>
      await _client.get('/users/$userId');
  Future<dynamic> updateUser(String userId, Map<String, dynamic> data) async =>
      await _client.put('/users/$userId', body: data);
  Future<dynamic> deleteUser(String userId) async =>
      await _client.delete('/users/$userId');
  Future<dynamic> changeUserStatus(String userId, String status) async =>
      await _client.patch('/users/$userId/status', body: {'status': status});
  Future<dynamic> assignRoles(String userId, List<String> roles) async =>
      await _client.put('/users/$userId/roles', body: {'roles': roles});
  Future<dynamic> assignStores(String userId, List<String> stores) async =>
      await _client.put('/users/$userId/stores', body: {'stores': stores});
  Future<dynamic> resetPin(String userId) async =>
      await _client.post('/users/$userId/reset-pin');
  Future<dynamic> getMyPermissions() async =>
      await _client.get('/users/me/permissions');
}
