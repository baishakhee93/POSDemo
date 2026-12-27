import 'package:get/get.dart';
import '../models/pos_models.dart';
import '../repositories/pos_repository.dart';

class SalesViewModel extends GetxController {
  final PosRepository _repository = PosRepository();

  var orders = <OrderModel>[].obs;
  var isProcessing = false.obs;

  Future<bool> completeCheckout(
    List<CartItemModel> items,
    double amount,
    String paymentMode,
    String? payerName,
  ) async {
    isProcessing.value = true;
    try {
      final orderId = 'POS-${DateTime.now().millisecondsSinceEpoch}';
      final orderData = {
        'orderId': orderId,
        'amount': amount,
        'paymentStatus': 'PAID',
        'paymentMode': paymentMode,
        'payerName': payerName ?? 'Walk-in Customer',
        'createdAt': DateTime.now().millisecondsSinceEpoch,
        'items': items
            .map(
              (i) => {
                'productId': i.product.id,
                'quantity': i.quantity,
                'price': i.product.pricePaise,
              },
            )
            .toList(),
      };

      final response = await _repository.createOrder(orderData);
      if (response is Map && response['orderId'] != null) {
        orders.insert(
          0,
          OrderModel.fromJson(Map<String, dynamic>.from(response)),
        );
      }
      return true;
    } catch (e) {
      Get.snackbar('Checkout failed', e.toString());
      return false;
    } finally {
      isProcessing.value = false;
    }
  }

  Future<void> loadOrders() async {
    try {
      orders.assignAll(await _repository.fetchOrders());
    } catch (e) {
      Get.snackbar('Sales history unavailable', e.toString());
    }
  }
}
