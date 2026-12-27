import '../api_client.dart';

class StorefrontService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listStorefrontProducts({Map<String, String>? query}) async =>
      await _client.get('/storefront/products', queryParams: query);

  Future<dynamic> searchStorefrontProducts(String q) async =>
      await _client.get('/storefront/products/search', queryParams: {'q': q});

  Future<dynamic> getStorefrontProductDetails(String productId) async =>
      await _client
          .get('/storefront/products/${Uri.encodeComponent(productId)}');

  Future<dynamic> listStorefrontCategories() async =>
      await _client.get('/storefront/categories');

  Future<dynamic> getStorefrontCategoryTree() async =>
      await _client.get('/storefront/categories/tree');

  Future<dynamic> listStorefrontBrands() async =>
      await _client.get('/storefront/brands');
}
