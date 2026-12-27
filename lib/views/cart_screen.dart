import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../viewmodels/cart_viewmodel.dart';
import '../viewmodels/sales_viewmodel.dart';

class CartScreen extends StatelessWidget {
  CartScreen({super.key});

  final CartViewModel cartVm = Get.find<CartViewModel>();
  final SalesViewModel salesVm = Get.put(SalesViewModel());
  final nameController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Current Cart',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            IconButton(
              icon: const Icon(Icons.delete_sweep, color: Colors.red),
              onPressed: () => cartVm.clearCart(),
            ),
          ],
        ),
        const Divider(),
        Expanded(
          child: Obx(() {
            final items = cartVm.cartItems.values.toList();
            if (items.isEmpty) {
              return const Center(
                child: Text(
                  'Cart is empty',
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
              );
            }
            return ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return ListTile(
                  title: Text(
                    item.product.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '₹${(item.product.pricePaise / 100).toStringAsFixed(2)} x ${item.quantity}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () =>
                            cartVm.updateQuantity(item.product.id, -1),
                      ),
                      Text(
                        '${item.quantity}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () =>
                            cartVm.updateQuantity(item.product.id, 1),
                      ),
                    ],
                  ),
                );
              },
            );
          }),
        ),
        const Divider(),
        TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Customer Name (Optional)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Total:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Obx(
              () => Text(
                '₹${(cartVm.subtotalPaise / 100).toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xff420037),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Obx(
          () => ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff420037),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            onPressed: cartVm.cartItems.isEmpty || salesVm.isProcessing.value
                ? null
                : () async {
                    final success = await salesVm.completeCheckout(
                      cartVm.cartItems.values.toList(),
                      cartVm.subtotalPaise / 100.0,
                      'CASH',
                      nameController.text.isEmpty ? null : nameController.text,
                    );
                    if (success) {
                      cartVm.clearCart();
                      Get.defaultDialog(
                        title: 'Checkout Successful',
                        middleText: 'Cash sale recorded by the server.',
                        textConfirm: 'OK',
                        confirmTextColor: Colors.white,
                        onConfirm: () => Get.back(),
                      );
                    }
                  },
            child: salesVm.isProcessing.value
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text(
                    'Record Cash Sale',
                    style: TextStyle(fontSize: 16),
                  ),
          ),
        ),
      ],
    );
  }
}
