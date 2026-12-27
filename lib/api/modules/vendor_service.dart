import '../api_client.dart';

class VendorService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> getDashboard() => _client.get('/vendor/dashboard');

  Future<dynamic> listStaff({Map<String, String>? query}) =>
      _client.get('/vendor/staff', queryParams: query);

  Future<dynamic> createStaff(Map<String, dynamic> data) =>
      _client.post('/vendor/staff', body: data);

  Future<dynamic> updateStaff(String staffId, Map<String, dynamic> data) =>
      _client.patch('/vendor/staff/${Uri.encodeComponent(staffId)}',
          body: data);

  Future<dynamic> listProducts({Map<String, String>? query}) =>
      _client.get('/vendor/products', queryParams: query);

  Future<dynamic> createProduct(Map<String, dynamic> data) =>
      _client.post('/vendor/products', body: data);

  Future<dynamic> updateProduct(String productId, Map<String, dynamic> data) =>
      _client.patch('/vendor/products/${Uri.encodeComponent(productId)}',
          body: data);

  Future<dynamic> listInventory({Map<String, String>? query}) =>
      _client.get('/vendor/inventory', queryParams: query);

  Future<dynamic> listStockMovements({Map<String, String>? query}) =>
      _client.get('/vendor/stock-movements', queryParams: query);

  Future<dynamic> adjustStock(Map<String, dynamic> data) =>
      _client.post('/vendor/stock-movements', body: data);

  Future<dynamic> listOrders({Map<String, String>? query}) =>
      _client.get('/vendor/orders', queryParams: query);

  Future<dynamic> getOrder(String fulfillmentId) =>
      _client.get('/vendor/orders/${Uri.encodeComponent(fulfillmentId)}');

  Future<dynamic> transitionOrder(
          String fulfillmentId, Map<String, dynamic> data) =>
      _client.post(
          '/vendor/orders/${Uri.encodeComponent(fulfillmentId)}/transitions',
          body: data);

  Future<dynamic> listPayouts({Map<String, String>? query}) =>
      _client.get('/vendor/payouts', queryParams: query);
}
