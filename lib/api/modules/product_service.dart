import '../api_client.dart';

class ProductService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> allProducts() async => await _client.get(
        '/products',
      );
  Future<dynamic> listProducts({int page = 0, int size = 20}) async =>
      await _client.get(
        '/products',
        queryParams: {'page': '$page', 'size': '$size'},
      );
  Future<dynamic> searchProducts(String q) async =>
      await _client.get('/products/search', queryParams: {'q': q});
  Future<dynamic> getProductDetails(String productId) async =>
      await _client.get('/products/$productId');
  Future<dynamic> scanBarcode(String barcode) async =>
      await _client.get('/products/barcode/$barcode');
  Future<dynamic> lookupSku(String sku) async =>
      await _client.get('/products/sku/$sku');
  Future<dynamic> addProduct(Map<String, dynamic> data) async =>
      await _client.post('/products', body: data);
  Future<dynamic> updateProduct(
    String productId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/products/$productId', body: data);
  Future<dynamic> archiveProduct(String productId) async =>
      await _client.delete('/products/$productId');
  Future<dynamic> adjustStock(String productId, int quantity) async =>
      await _client.patch(
        '/products/$productId/stock',
        body: {'quantity': quantity},
      );
  Future<dynamic> bulkImport(List<Map<String, dynamic>> items) async =>
      await _client.post('/products/bulk-import', body: {'items': items});
  Future<dynamic> exportProducts() async =>
      await _client.get('/products/export');
  Future<dynamic> updatePrice(String productId, double price) async =>
      await _client.put('/products/$productId/price', body: {'price': price});
  Future<dynamic> attachImage(String productId, String imageUrl) async =>
      await _client.post(
        '/products/$productId/images',
        body: {'imageUrl': imageUrl},
      );
  Future<dynamic> getVariants(String productId) async =>
      await _client.get('/products/$productId/variants');
  Future<dynamic> createVariant(
    String productId,
    Map<String, dynamic> data,
  ) async =>
      await _client.post('/products/$productId/variants', body: data);
  Future<dynamic> assignBarcode(String productId, String barcode) async =>
      await _client.post(
        '/products/$productId/barcodes',
        body: {'barcode': barcode},
      );
  Future<dynamic> getPriceHistory(String productId) async =>
      await _client.get('/products/$productId/price-history');
}
