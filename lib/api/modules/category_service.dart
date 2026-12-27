import '../api_client.dart';

class CategoryService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listCategories() async => await _client.get('/categories');
  Future<dynamic> categoryTree() async => await _client.get('/categories/tree');
  Future<dynamic> createCategory(Map<String, dynamic> data) async =>
      await _client.post('/categories', body: data);
  Future<dynamic> getCategoryDetails(String categoryId) async =>
      await _client.get('/categories/$categoryId');
  Future<dynamic> updateCategory(
    String categoryId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/categories/$categoryId', body: data);
  Future<dynamic> deleteCategory(String categoryId) async =>
      await _client.delete('/categories/$categoryId');
  Future<dynamic> listBrands() async => await _client.get('/brands');
  Future<dynamic> createBrand(Map<String, dynamic> data) async =>
      await _client.post('/brands', body: data);
  Future<dynamic> updateBrand(
    String brandId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/brands/$brandId', body: data);
  Future<dynamic> deleteBrand(String brandId) async =>
      await _client.delete('/brands/$brandId');
}
