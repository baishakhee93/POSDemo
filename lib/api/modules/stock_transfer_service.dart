import '../api_client.dart';

class StockTransferService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listStockTransfers() async =>
      await _client.get('/stock-transfers');
  Future<dynamic> createStockTransfer(Map<String, dynamic> data) async =>
      await _client.post('/stock-transfers', body: data);
  Future<dynamic> getTransferDetails(String transferId) async =>
      await _client.get('/stock-transfers/$transferId');
  Future<dynamic> approveTransfer(String transferId) async =>
      await _client.post('/stock-transfers/$transferId/approve');
  Future<dynamic> dispatchTransfer(String transferId) async =>
      await _client.post('/stock-transfers/$transferId/dispatch');
  Future<dynamic> receiveTransfer(String transferId) async =>
      await _client.post('/stock-transfers/$transferId/receive');
  Future<dynamic> cancelTransfer(String transferId) async =>
      await _client.post('/stock-transfers/$transferId/cancel');
}
