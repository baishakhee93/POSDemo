import '../api_client.dart';

class CartService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> createCart(Map<String, dynamic> data) async =>
      await _client.post('/carts', body: data);
  Future<dynamic> getCart(String cartId) async =>
      await _client.get('/carts/$cartId');
  Future<dynamic> addItem(String cartId, Map<String, dynamic> data) async =>
      await _client.post('/carts/$cartId/items', body: data);
  Future<dynamic> updateItem(
    String cartId,
    String cartItemId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/carts/$cartId/items/$cartItemId', body: data);
  Future<dynamic> removeItem(String cartId, String cartItemId) async =>
      await _client.delete('/carts/$cartId/items/$cartItemId');
  Future<dynamic> applyDiscount(
    String cartId,
    Map<String, dynamic> data,
  ) async =>
      await _client.post('/carts/$cartId/discount', body: data);
  Future<dynamic> holdBill(String cartId) async =>
      await _client.post('/carts/$cartId/hold');
  Future<dynamic> resumeBill(String cartId) async =>
      await _client.post('/carts/$cartId/resume');
  Future<dynamic> getHeldBills() async => await _client.get('/carts/held');
  Future<dynamic> clearCart(String cartId) async =>
      await _client.delete('/carts/$cartId');
  Future<dynamic> calculateCart(String cartId) async =>
      await _client.post('/carts/$cartId/calculate');
}
