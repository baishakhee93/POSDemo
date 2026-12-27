import '../api_client.dart';

class InventoryService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> currentStock() async => await _client.get('/inventory');
  Future<dynamic> lowStock() async => await _client.get('/inventory/low-stock');
  Future<dynamic> outOfStock() async =>
      await _client.get('/inventory/out-of-stock');
  Future<dynamic> expiring(int days) async =>
      await _client.get('/inventory/expiring', queryParams: {'days': '$days'});
  Future<dynamic> productStock(String productId) async =>
      await _client.get('/inventory/products/$productId');
  Future<dynamic> adjustment(Map<String, dynamic> data) async =>
      await _client.post('/inventory/adjustments', body: data);
  Future<dynamic> stockIn(Map<String, dynamic> data) async =>
      await _client.post('/inventory/stock-in', body: data);
  Future<dynamic> stockOut(Map<String, dynamic> data) async =>
      await _client.post('/inventory/stock-out', body: data);
  Future<dynamic> movements(String productId) async => await _client.get(
        '/inventory/movements',
        queryParams: {'productId': productId},
      );
  Future<dynamic> startCount(Map<String, dynamic> data) async =>
      await _client.post('/inventory/counts', body: data);
  Future<dynamic> updateCount(
    String countId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/inventory/counts/$countId', body: data);
  Future<dynamic> completeCount(String countId) async =>
      await _client.post('/inventory/counts/$countId/complete');
  Future<dynamic> valuation() async =>
      await _client.get('/inventory/valuation');
}
