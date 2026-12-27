import '../api_client.dart';

class MarketplaceService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> getActiveCart() => _client.get('/cart');

  Future<dynamic> addCartItem(Map<String, dynamic> data) =>
      _client.post('/cart/items', body: data);

  Future<dynamic> updateCartItem(
          String cartItemId, Map<String, dynamic> data) =>
      _client.patch('/cart/items/${Uri.encodeComponent(cartItemId)}',
          body: data);

  Future<dynamic> removeCartItem(String cartItemId) =>
      _client.delete('/cart/items/${Uri.encodeComponent(cartItemId)}');

  Future<dynamic> listAddresses({Map<String, String>? query}) =>
      _client.get('/addresses', queryParams: query);

  Future<dynamic> addAddress(Map<String, dynamic> data) =>
      _client.post('/addresses', body: data);

  Future<dynamic> updateAddress(String addressId, Map<String, dynamic> data) =>
      _client.patch('/addresses/${Uri.encodeComponent(addressId)}', body: data);

  Future<dynamic> deleteAddress(String addressId) =>
      _client.delete('/addresses/${Uri.encodeComponent(addressId)}');

  Future<dynamic> quoteCheckout(Map<String, dynamic> data) =>
      _client.post('/checkout/quote', body: data);

  Future<dynamic> trackOrder(String orderId) =>
      _client.get('/orders/${Uri.encodeComponent(orderId)}/tracking');

  Future<dynamic> requestCancellation(
          String orderId, Map<String, dynamic> data) =>
      _client.post(
          '/orders/${Uri.encodeComponent(orderId)}/cancellation-requests',
          body: data);

  Future<dynamic> requestReturn(String orderId, Map<String, dynamic> data) =>
      _client.post('/orders/${Uri.encodeComponent(orderId)}/returns',
          body: data);

  Future<dynamic> submitProductReview(
          String productId, Map<String, dynamic> data) =>
      _client.post('/products/${Uri.encodeComponent(productId)}/reviews',
          body: data);
}
