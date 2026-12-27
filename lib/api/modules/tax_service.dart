import '../api_client.dart';

class TaxService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listTaxRates() async => await _client.get('/tax-rates');
  Future<dynamic> createTaxRate(Map<String, dynamic> data) async =>
      await _client.post('/tax-rates', body: data);
  Future<dynamic> updateTaxRate(
    String taxRateId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/tax-rates/$taxRateId', body: data);
  Future<dynamic> listTaxGroups() async => await _client.get('/tax-groups');
  Future<dynamic> createTaxGroup(Map<String, dynamic> data) async =>
      await _client.post('/tax-groups', body: data);
  Future<dynamic> calculateTax(Map<String, dynamic> data) async =>
      await _client.post('/tax/calculate', body: data);
  Future<dynamic> listHsnCodes() async => await _client.get('/tax/hsn-codes');
  Future<dynamic> gstSalesReport() async => await _client.get('/reports/gst');
}
