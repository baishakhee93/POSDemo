import '../api/ipypos_api.dart';
import '../models/pos_models.dart';

class PosRepository {
  final AuthService _authService = AuthService();
  final ProductService _productService = ProductService();
  final SalesService _salesService = SalesService();
  final DashboardService _dashboardService = DashboardService();

  Future<dynamic> login(String username, String password) async {
    return await _authService.login(username, password);
  }

  Future<List<ProductModel>> fetchProducts() async {
    final response = await _productService.listProducts();
    final list = response is Map ? response['content'] : response;
    if (list is! List) throw const FormatException('Invalid product response.');
    return list
        .map(
          (item) =>
              ProductModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<List<OrderModel>> fetchOrders() async {
    final response = await _salesService.listOrders();
    final list = response is Map ? response['content'] : response;
    if (list is! List) throw const FormatException('Invalid order response.');
    return list
        .map(
          (item) => OrderModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<dynamic> createOrder(Map<String, dynamic> orderData) async {
    return await _salesService.createOrder(orderData);
  }

  Future<dynamic> getDashboardSummary() async {
    return _dashboardService.dashboardSummary();
  }
}
