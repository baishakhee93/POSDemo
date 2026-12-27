import 'package:get/get.dart';
import '../models/pos_models.dart';

class CartViewModel extends GetxController {
  var cartItems = <String, CartItemModel>{}.obs;

  int get itemCount =>
      cartItems.values.fold(0, (sum, item) => sum + item.quantity);

  int get subtotalPaise =>
      cartItems.values.fold(0, (sum, item) => sum + item.totalPaise);

  void addToCart(ProductModel product) {
    if (cartItems.containsKey(product.id)) {
      cartItems[product.id]!.quantity++;
      cartItems.refresh();
    } else {
      cartItems[product.id] = CartItemModel(product: product, quantity: 1);
    }
  }

  void updateQuantity(String productId, int delta) {
    if (!cartItems.containsKey(productId)) return;
    final newQty = cartItems[productId]!.quantity + delta;
    if (newQty <= 0) {
      cartItems.remove(productId);
    } else {
      cartItems[productId]!.quantity = newQty;
      cartItems.refresh();
    }
  }

  void clearCart() {
    cartItems.clear();
  }
}
