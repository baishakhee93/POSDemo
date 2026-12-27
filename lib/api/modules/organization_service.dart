import '../api_client.dart';

class OrganizationService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listOrganizations() async =>
      await _client.get('/organizations');
  Future<dynamic> createOrganization(Map<String, dynamic> data) async =>
      await _client.post('/organizations', body: data);
  Future<dynamic> getOrganizationDetails(String orgId) async =>
      await _client.get('/organizations/$orgId');
  Future<dynamic> updateOrganization(
    String orgId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/organizations/$orgId', body: data);
  Future<dynamic> listStores() async => await _client.get('/stores');
  Future<dynamic> createStore(Map<String, dynamic> data) async =>
      await _client.post('/stores', body: data);
  Future<dynamic> getStoreDetails(String storeId) async =>
      await _client.get('/stores/$storeId');
  Future<dynamic> updateStore(
    String storeId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/stores/$storeId', body: data);
  Future<dynamic> changeStoreStatus(String storeId, String status) async =>
      await _client.patch('/stores/$storeId/status', body: {'status': status});
  Future<dynamic> listStoreEmployees(String storeId) async =>
      await _client.get('/stores/$storeId/users');
  Future<dynamic> getStoreSummary(String storeId) async =>
      await _client.get('/stores/$storeId/summary');
}
