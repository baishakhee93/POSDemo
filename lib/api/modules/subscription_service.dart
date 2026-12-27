import '../api_client.dart';

class SubscriptionService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listPlans() async => await _client.get('/plans');
  Future<dynamic> createPlan(Map<String, dynamic> data) async =>
      await _client.post('/plans', body: data);
  Future<dynamic> updatePlan(String planId, Map<String, dynamic> data) async =>
      await _client.put('/plans/$planId', body: data);
  Future<dynamic> getCurrentSubscription() async =>
      await _client.get('/subscriptions/current');
  Future<dynamic> createSubscription(Map<String, dynamic> data) async =>
      await _client.post('/subscriptions', body: data);
  Future<dynamic> upgradeSubscription(
    String subscriptionId,
    Map<String, dynamic> data,
  ) async =>
      await _client.post('/subscriptions/$subscriptionId/upgrade', body: data);
  Future<dynamic> cancelSubscription(String subscriptionId) async =>
      await _client.post('/subscriptions/$subscriptionId/cancel');
  Future<dynamic> subscriptionInvoices(String subscriptionId) async =>
      await _client.get('/subscriptions/$subscriptionId/invoices');
}
