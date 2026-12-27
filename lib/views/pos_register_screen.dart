import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../viewmodels/product_viewmodel.dart';
import '../viewmodels/cart_viewmodel.dart';
import 'cart_screen.dart';

class PosRegisterScreen extends StatelessWidget {
  PosRegisterScreen({super.key});

  final ProductViewModel productVm = Get.put(ProductViewModel());
  final CartViewModel cartVm = Get.put(CartViewModel());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BaishakheeMarket POS'),
        backgroundColor: const Color(0xff420037),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => productVm.fetchProducts(),
          ),
        ],
      ),
      body: Flex(
        direction: MediaQuery.sizeOf(context).width >= 850
            ? Axis.horizontal
            : Axis.vertical,
        children: [
          // Left: Product Catalog Grid
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    onChanged: (val) => productVm.filterProducts(val),
                    decoration: const InputDecoration(
                      labelText: 'Search products...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Obx(() {
                      if (productVm.isLoading.value) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (productVm.filteredProducts.isEmpty) {
                        return Center(
                          child: Text(
                            productVm.errorMessage.value ??
                                'No products found.',
                          ),
                        );
                      }
                      return GridView.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount:
                              MediaQuery.sizeOf(context).width >= 850 ? 3 : 2,
                          mainAxisExtent: 145,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                        ),
                        itemCount: productVm.filteredProducts.length,
                        itemBuilder: (context, index) {
                          final p = productVm.filteredProducts[index];
                          return InkWell(
                            onTap: () => cartVm.addToCart(p),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    p.icon,
                                    style: const TextStyle(fontSize: 36),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    p.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '₹${(p.pricePaise / 100).toStringAsFixed(2)} (${p.unit})',
                                    style: const TextStyle(color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
          // Right: Active Cart Summary
          Expanded(
            flex: 2,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: CartScreen(),
            ),
          ),
        ],
      ),
    );
  }
}
