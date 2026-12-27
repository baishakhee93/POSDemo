import '../api_client.dart';

class CustomerService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listCustomers() async => await _client.get('/customers');
  Future<dynamic> searchCustomers(String q) async =>
      await _client.get('/customers/search', queryParams: {'q': q});
  Future<dynamic> registerCustomer(Map<String, dynamic> data) async =>
      await _client.post('/customers', body: data);
  Future<dynamic> getCustomerDetails(String customerId) async =>
      await _client.get('/customers/$customerId');
  Future<dynamic> updateCustomer(
    String customerId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/customers/$customerId', body: data);
  Future<dynamic> archiveCustomer(String customerId) async =>
      await _client.delete('/customers/$customerId');
  Future<dynamic> customerOrders(String customerId) async =>
      await _client.get('/customers/$customerId/orders');
  Future<dynamic> customerLoyalty(String customerId) async =>
      await _client.get('/customers/$customerId/loyalty');
  Future<dynamic> customerInvoices(String customerId) async =>
      await _client.get('/customers/$customerId/invoices');
}
