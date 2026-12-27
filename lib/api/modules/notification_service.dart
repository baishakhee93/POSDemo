import '../api_client.dart';

class NotificationService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listNotifications() async =>
      await _client.get('/notifications');
  Future<dynamic> unreadCount() async =>
      await _client.get('/notifications/unread-count');
  Future<dynamic> markRead(String notificationId) async =>
      await _client.patch('/notifications/$notificationId/read');
  Future<dynamic> markAllRead() async =>
      await _client.patch('/notifications/read-all');
  Future<dynamic> registerPushToken(String token) async =>
      await _client.post('/notifications/device-token', body: {'token': token});
  Future<dynamic> getPreferences() async =>
      await _client.get('/notifications/preferences');
  Future<dynamic> updatePreferences(Map<String, dynamic> data) async =>
      await _client.put('/notifications/preferences', body: data);
}
