import '../api_client.dart';

class SupplierService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listSuppliers() async => await _client.get('/suppliers');
  Future<dynamic> addSupplier(Map<String, dynamic> data) async =>
      await _client.post('/suppliers', body: data);
  Future<dynamic> getSupplierDetails(String supplierId) async =>
      await _client.get('/suppliers/$supplierId');
  Future<dynamic> updateSupplier(
    String supplierId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/suppliers/$supplierId', body: data);
  Future<dynamic> archiveSupplier(String supplierId) async =>
      await _client.delete('/suppliers/$supplierId');
  Future<dynamic> listPurchaseOrders() async =>
      await _client.get('/purchase-orders');
  Future<dynamic> createPurchaseOrder(Map<String, dynamic> data) async =>
      await _client.post('/purchase-orders', body: data);
  Future<dynamic> getPurchaseOrderDetails(String poId) async =>
      await _client.get('/purchase-orders/$poId');
  Future<dynamic> updatePurchaseOrder(
    String poId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/purchase-orders/$poId', body: data);
  Future<dynamic> approvePurchaseOrder(String poId) async =>
      await _client.post('/purchase-orders/$poId/approve');
  Future<dynamic> receiveGoods(String poId, Map<String, dynamic> data) async =>
      await _client.post('/purchase-orders/$poId/receive', body: data);
  Future<dynamic> cancelPurchaseOrder(String poId) async =>
      await _client.post('/purchase-orders/$poId/cancel');
  Future<dynamic> goodsReceiptHistory(String poId) async =>
      await _client.get('/purchase-orders/$poId/receipts');
}
