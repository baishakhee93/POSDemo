import '../api_client.dart';

class DiscountService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listDiscounts() async => await _client.get('/discounts');
  Future<dynamic> createDiscount(Map<String, dynamic> data) async =>
      await _client.post('/discounts', body: data);
  Future<dynamic> updateDiscount(
    String discountId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/discounts/$discountId', body: data);
  Future<dynamic> deleteDiscount(String discountId) async =>
      await _client.delete('/discounts/$discountId');
  Future<dynamic> validateDiscountCode(String code) async =>
      await _client.post('/discounts/validate', body: {'code': code});
  Future<dynamic> listPromotions() async => await _client.get('/promotions');
  Future<dynamic> createPromotion(Map<String, dynamic> data) async =>
      await _client.post('/promotions', body: data);
  Future<dynamic> updatePromotion(
    String promotionId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/promotions/$promotionId', body: data);
  Future<dynamic> validateCoupon(String coupon) async =>
      await _client.post('/coupons/validate', body: {'coupon': coupon});
}
