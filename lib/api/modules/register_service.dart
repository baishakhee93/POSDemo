import '../api_client.dart';

class RegisterService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listRegisters() async => await _client.get('/registers');
  Future<dynamic> createRegister(Map<String, dynamic> data) async =>
      await _client.post('/registers', body: data);
  Future<dynamic> openShift(Map<String, dynamic> data) async =>
      await _client.post('/shifts/open', body: data);
  Future<dynamic> closeShift(String shiftId, Map<String, dynamic> data) async =>
      await _client.post('/shifts/$shiftId/close', body: data);
  Future<dynamic> getCurrentShift() async =>
      await _client.get('/shifts/current');
  Future<dynamic> shiftHistory() async => await _client.get('/shifts');
  Future<dynamic> shiftSummary(String shiftId) async =>
      await _client.get('/shifts/$shiftId/summary');
  Future<dynamic> cashIn(String shiftId, Map<String, dynamic> data) async =>
      await _client.post('/shifts/$shiftId/cash-in', body: data);
  Future<dynamic> cashOut(String shiftId, Map<String, dynamic> data) async =>
      await _client.post('/shifts/$shiftId/cash-out', body: data);
  Future<dynamic> shiftTransactions(String shiftId) async =>
      await _client.get('/shifts/$shiftId/transactions');
  Future<dynamic> shiftReconciliation(String shiftId) async =>
      await _client.get('/shifts/$shiftId/reconciliation');
}
