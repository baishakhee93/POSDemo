import '../api_client.dart';

class DeviceService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> registerDevice(Map<String, dynamic> data) async =>
      await _client.post('/devices/register', body: data);
  Future<dynamic> listDevices() async => await _client.get('/devices');
  Future<dynamic> getDeviceDetails(String deviceId) async =>
      await _client.get('/devices/$deviceId');
  Future<dynamic> deviceHeartbeat(String deviceId) async =>
      await _client.post('/devices/$deviceId/heartbeat');
  Future<dynamic> changeDeviceStatus(String deviceId, bool enabled) async =>
      await _client.patch(
        '/devices/$deviceId/status',
        body: {'enabled': enabled},
      );
  Future<dynamic> unregisterDevice(String deviceId) async =>
      await _client.delete('/devices/$deviceId');
  Future<dynamic> listTerminals() async => await _client.get('/terminals');
  Future<dynamic> createTerminal(Map<String, dynamic> data) async =>
      await _client.post('/terminals', body: data);
  Future<dynamic> updateTerminal(
    String terminalId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/terminals/$terminalId', body: data);
}
