import '../api_client.dart';

class ReturnService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listReturns() async => await _client.get('/returns');
  Future<dynamic> requestReturn(Map<String, dynamic> data) async =>
      await _client.post('/returns', body: data);
  Future<dynamic> getReturnDetails(String returnId) async =>
      await _client.get('/returns/$returnId');
  Future<dynamic> approveReturn(String returnId) async =>
      await _client.post('/returns/$returnId/approve');
  Future<dynamic> rejectReturn(String returnId) async =>
      await _client.post('/returns/$returnId/reject');
  Future<dynamic> processRefund(
    String returnId,
    Map<String, dynamic> data,
  ) async =>
      await _client.post('/returns/$returnId/refund', body: data);
  Future<dynamic> restockItems(String returnId) async =>
      await _client.post('/returns/$returnId/restock');
  Future<dynamic> refundHistory() async => await _client.get('/refunds');
}
