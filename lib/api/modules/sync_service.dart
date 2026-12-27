import '../api_client.dart';

class SyncService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> bootstrap() async => await _client.get('/sync/bootstrap');
  Future<dynamic> pushTransactions(
    List<Map<String, dynamic>> transactions,
  ) async =>
      await _client.post('/sync/push', body: {'transactions': transactions});
  Future<dynamic> pullChanges(String since) async =>
      await _client.get('/sync/pull', queryParams: {'since': since});
  Future<dynamic> syncStatus(String deviceId) async =>
      await _client.get('/sync/status', queryParams: {'deviceId': deviceId});
  Future<dynamic> unresolvedConflicts() async =>
      await _client.get('/sync/conflicts');
  Future<dynamic> resolveConflict(
    String conflictId,
    Map<String, dynamic> resolution,
  ) async =>
      await _client.post(
        '/sync/conflicts/$conflictId/resolve',
        body: resolution,
      );
  Future<dynamic> lastCheckpoint(String deviceId) async => await _client.get(
        '/sync/checkpoint',
        queryParams: {'deviceId': deviceId},
      );
}
