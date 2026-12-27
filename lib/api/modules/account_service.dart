import '../api_client.dart';

class AccountService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> registerCustomer(Map<String, dynamic> data) =>
      _client.post('/users/register', body: data, authenticated: false);

  Future<dynamic> registerVendor(Map<String, dynamic> data) =>
      _client.post('/vendors/register', body: data, authenticated: false);

  Future<dynamic> getCurrentProfile() => _client.get('/me');
}
