import 'package:get/get.dart';
import '../models/pos_models.dart';
import '../repositories/pos_repository.dart';

class ProductViewModel extends GetxController {
  final PosRepository _repository = PosRepository();

  var products = <ProductModel>[].obs;
  var filteredProducts = <ProductModel>[].obs;
  final errorMessage = RxnString();
  var isLoading = false.obs;
  var searchQuery = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchProducts();
  }

  Future<void> fetchProducts() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final list = await _repository.fetchProducts();
      products.assignAll(list);
      filteredProducts.assignAll(list);
    } catch (e) {
      errorMessage.value = "Could not load products. $e";
    } finally {
      isLoading.value = false;
    }
  }

  void filterProducts(String query) {
    searchQuery.value = query;
    if (query.isEmpty) {
      filteredProducts.assignAll(products);
    } else {
      filteredProducts.assignAll(
        products
            .where((p) => p.name.toLowerCase().contains(query.toLowerCase()))
            .toList(),
      );
    }
  }
}
