import '../api_client.dart';

class SalesService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> createSale(Map<String, dynamic> data) async =>
      await _client.post('/sales', body: data);
  Future<dynamic> salesHistory() async => await _client.get('/sales');
  Future<dynamic> todaysSales() async => await _client.get('/sales/today');
  Future<dynamic> searchSales(String q) async =>
      await _client.get('/sales/search', queryParams: {'q': q});
  Future<dynamic> getSaleDetails(String saleId) async =>
      await _client.get('/sales/$saleId');
  Future<dynamic> completeSale(String saleId) async =>
      await _client.post('/sales/$saleId/complete');
  Future<dynamic> cancelSale(String saleId) async =>
      await _client.post('/sales/$saleId/cancel');
  Future<dynamic> voidSale(String saleId) async =>
      await _client.post('/sales/$saleId/void');
  Future<dynamic> getSaleItems(String saleId) async =>
      await _client.get('/sales/$saleId/items');
  Future<dynamic> getSalePayments(String saleId) async =>
      await _client.get('/sales/$saleId/payments');
  Future<dynamic> getSaleReceipt(String saleId) async =>
      await _client.get('/sales/$saleId/receipt');

  // Legacy Orders
  Future<dynamic> createOrder(Map<String, dynamic> data) async =>
      await _client.post('/orders', body: data);
  Future<dynamic> listOrders() async => await _client.get('/orders');
  Future<dynamic> getOrderById(String orderId) async =>
      await _client.get('/orders/$orderId');
  Future<dynamic> getOrderByNumber(String orderNumber) async =>
      await _client.get('/orders/number/$orderNumber');
  Future<dynamic> refundOrder(
    String orderId,
    Map<String, dynamic> data,
  ) async =>
      await _client.post('/orders/$orderId/refund', body: data);
}
