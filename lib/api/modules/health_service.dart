import '../api_client.dart';

class HealthService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> healthCheck() async => await _client.get('/health');
  Future<dynamic> apiVersion() async => await _client.get('/version');
  Future<dynamic> appConfig() async => await _client.get('/app/config');
  Future<dynamic> updateCheck(String clientVersion) async => await _client.get(
        '/app/update-check',
        queryParams: {'clientVersion': clientVersion},
      );
  Future<dynamic> maintenanceStatus() async =>
      await _client.get('/app/maintenance-status');
}
