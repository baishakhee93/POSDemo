import '../api_client.dart';

class PosRegisterService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> findProducts({String? barcode, Map<String, String>? query}) =>
      _client.get('/pos/products',
          queryParams: {...?query, if (barcode != null) 'barcode': barcode});

  Future<dynamic> quoteSale(Map<String, dynamic> data) =>
      _client.post('/pos/sales/quote', body: data);

  Future<dynamic> createSale(Map<String, dynamic> data) =>
      _client.post('/pos/sales', body: data);

  Future<dynamic> listSales({Map<String, String>? query}) =>
      _client.get('/pos/sales', queryParams: query);

  Future<dynamic> getSale(String posSaleId) =>
      _client.get('/pos/sales/${Uri.encodeComponent(posSaleId)}');

  Future<dynamic> getReceipt(String posSaleId) =>
      _client.get('/pos/sales/${Uri.encodeComponent(posSaleId)}/receipt');

  Future<dynamic> recordCashPayment(
          String posSaleId, Map<String, dynamic> data) =>
      _client.post('/pos/sales/${Uri.encodeComponent(posSaleId)}/cash-payments',
          body: data);

  Future<dynamic> requestReturn(String posSaleId, Map<String, dynamic> data) =>
      _client.post('/pos/sales/${Uri.encodeComponent(posSaleId)}/returns',
          body: data);

  Future<dynamic> getSalesReport({Map<String, String>? query}) =>
      _client.get('/pos/reports/sales', queryParams: query);

  Future<dynamic> getShiftsReport({Map<String, String>? query}) =>
      _client.get('/pos/reports/shifts', queryParams: query);
}
