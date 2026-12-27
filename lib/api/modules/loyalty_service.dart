import '../api_client.dart';

class LoyaltyService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listLoyaltyPrograms() async =>
      await _client.get('/loyalty/programs');
  Future<dynamic> createLoyaltyProgram(Map<String, dynamic> data) async =>
      await _client.post('/loyalty/programs', body: data);
  Future<dynamic> getCustomerBalance(String customerId) async =>
      await _client.get('/loyalty/customers/$customerId/balance');
  Future<dynamic> earnPoints(Map<String, dynamic> data) async =>
      await _client.post('/loyalty/earn', body: data);
  Future<dynamic> redeemPoints(Map<String, dynamic> data) async =>
      await _client.post('/loyalty/redeem', body: data);
  Future<dynamic> loyaltyTransactions(String customerId) async => await _client
      .get('/loyalty/transactions', queryParams: {'customerId': customerId});
}
