import '../api_client.dart';

class AdminService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> getDashboard() => _client.get('/admin/dashboard');

  Future<dynamic> listVendors(
          {String? status = 'PENDING', Map<String, String>? query}) =>
      _client.get('/admin/vendors',
          queryParams: {...?query, if (status != null) 'status': status});

  Future<dynamic> getVendor(String vendorId) =>
      _client.get('/admin/vendors/${Uri.encodeComponent(vendorId)}');

  Future<dynamic> decideVendor(String vendorId, Map<String, dynamic> data) =>
      _client.post('/admin/vendors/${Uri.encodeComponent(vendorId)}/decisions',
          body: data);

  Future<dynamic> listCustomers(
          {String? status = 'PENDING', Map<String, String>? query}) =>
      _client.get('/admin/users',
          queryParams: {...?query, if (status != null) 'status': status});

  Future<dynamic> getCustomer(String userId) =>
      _client.get('/admin/users/${Uri.encodeComponent(userId)}');

  Future<dynamic> decideCustomer(String userId, Map<String, dynamic> data) =>
      _client.post('/admin/users/${Uri.encodeComponent(userId)}/decisions',
          body: data);

  Future<dynamic> listActivity({Map<String, String>? query}) =>
      _client.get('/admin/activity', queryParams: query);

  Future<dynamic> listOrders({Map<String, String>? query}) =>
      _client.get('/admin/orders', queryParams: query);

  Future<dynamic> listDisputes({Map<String, String>? query}) =>
      _client.get('/admin/disputes', queryParams: query);

  Future<dynamic> resolveDispute(String disputeId, Map<String, dynamic> data) =>
      _client.patch('/admin/disputes/${Uri.encodeComponent(disputeId)}',
          body: data);

  Future<dynamic> transferPayout(String payoutId,
          {Map<String, dynamic>? data}) =>
      _client.post('/admin/payouts/${Uri.encodeComponent(payoutId)}/transfer',
          body: data);
}
