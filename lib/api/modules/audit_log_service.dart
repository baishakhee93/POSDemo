import '../api_client.dart';

class AuditLogService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listAuditLogs() async => await _client.get('/audit-logs');
  Future<dynamic> getAuditLogDetails(String auditId) async =>
      await _client.get('/audit-logs/$auditId');
  Future<dynamic> auditLogsByUser(String userId) async =>
      await _client.get('/audit-logs/users/$userId');
  Future<dynamic> auditLogsByStore(String storeId) async =>
      await _client.get('/audit-logs/stores/$storeId');
  Future<dynamic> exportAuditLogsCsv() async =>
      await _client.get('/audit-logs/export');
}
