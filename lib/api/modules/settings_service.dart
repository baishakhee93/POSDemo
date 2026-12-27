import '../api_client.dart';

class SettingsService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> getGlobalSettings() async => await _client.get('/settings');
  Future<dynamic> updateGlobalSettings(Map<String, dynamic> data) async =>
      await _client.put('/settings', body: data);
  Future<dynamic> getStoreSettings(String storeId) async =>
      await _client.get('/settings/store/$storeId');
  Future<dynamic> updateStoreSettings(
    String storeId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/settings/store/$storeId', body: data);
  Future<dynamic> getCurrencySettings() async =>
      await _client.get('/settings/currency');
  Future<dynamic> getReceiptSettings() async =>
      await _client.get('/settings/receipt');
  Future<dynamic> updateReceiptSettings(Map<String, dynamic> data) async =>
      await _client.put('/settings/receipt', body: data);
  Future<dynamic> getPaymentSettings() async =>
      await _client.get('/settings/payment');
  Future<dynamic> updatePaymentSettings(Map<String, dynamic> data) async =>
      await _client.put('/settings/payment', body: data);
  Future<dynamic> getFeatureFlags() async =>
      await _client.get('/settings/features');
}
