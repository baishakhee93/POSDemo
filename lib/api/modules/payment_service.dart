import '../api_client.dart';

class PaymentService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listPaymentMethods() async =>
      await _client.get('/payment-methods');
  Future<dynamic> initiatePayment(Map<String, dynamic> data) async =>
      await _client.post('/payments/initiate', body: data);
  Future<dynamic> getPaymentDetails(String paymentId) async =>
      await _client.get('/payments/$paymentId');
  Future<dynamic> verifyPaymentStatus(String paymentId) async =>
      await _client.get('/payments/$paymentId/status');
  Future<dynamic> recordCashPayment(Map<String, dynamic> data) async =>
      await _client.post('/payments/cash', body: data);
  Future<dynamic> recordSplitPayment(Map<String, dynamic> data) async =>
      await _client.post('/payments/split', body: data);
  Future<dynamic> cancelPayment(String paymentId) async =>
      await _client.post('/payments/$paymentId/cancel');
  Future<dynamic> refundPayment(
    String paymentId,
    Map<String, dynamic> data,
  ) async =>
      await _client.post('/payments/$paymentId/refund', body: data);
  Future<dynamic> paymentRefunds(String paymentId) async =>
      await _client.get('/payments/$paymentId/refunds');
  Future<dynamic> paymentReconciliation() async =>
      await _client.get('/payments/reconciliation');
}
