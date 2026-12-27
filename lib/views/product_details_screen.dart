import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({
    super.key,
    required this.product,
    required this.onAddToCart,
    required this.onBuyNow,
    required this.cartQuantity,
  });

  final Map<String, dynamic> product;
  final Function(String id, int delta) onAddToCart;
  final Function(String id) onBuyNow;
  final int cartQuantity;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int quantity = 1;
  bool isFavorite = false;
  int selectedSizeIndex = 0;
  int selectedSugarIndex = 0;
  final noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    quantity = widget.cartQuantity > 0 ? widget.cartQuantity : 1;
  }

  @override
  void dispose() {
    noteController.dispose();
    super.dispose();
  }

  Widget buildActionRow(double totalPrice, String id, String name) => Row(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xff6D0457)),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove, color: Color(0xff6D0457)),
                  onPressed: () {
                    if (quantity > 1) setState(() => quantity--);
                  },
                ),
                Text(
                  '$quantity',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xff6D0457),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add, color: Color(0xff6D0457)),
                  onPressed: () => setState(() => quantity++),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff6D0457),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              onPressed: () {
                widget.onAddToCart(id, quantity);
                widget.onBuyNow(id);
                Get.snackbar(
                  'Added to Cart',
                  '$quantity x $name added to your cart.',
                  backgroundColor: const Color(0xff6D0457),
                  colorText: Colors.white,
                );
                Navigator.pop(context);
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.shopping_bag_outlined, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Add to cart · ₹${totalPrice.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final id = p['id']?.toString() ?? 'p1';
    final name = p['name']?.toString() ?? 'Product';
    final categoryName = p['categoryName']?.toString() ??
        p['category']?.toString() ??
        'Hot coffee';
    final rawPrice = p['pricePaise'] ?? p['price'] ?? 0;
    final pricePaise = rawPrice is num
        ? (rawPrice < 1000 ? (rawPrice * 100).round() : rawPrice.toInt())
        : 380;
    final icon = p['icon']?.toString() ?? '🛍️';
    final imageUrl =
        p['imageUrl']?.toString() ?? p['imageUrls']?.toString() ?? '';
    final description = p['description']?.toString() ??
        'Espresso and hot water with a smooth, bold finish.';

    String resolveImageUrl(dynamic url) {
      if (url == null) return '';
      final str = url.toString().trim();
      if (str.isEmpty) return '';
      if (str.startsWith('http://') || str.startsWith('https://')) return str;
      const serverBase = 'http://localhost:8080';
      if (str.startsWith('/api/v1')) return '$serverBase$str';
      if (str.startsWith('/')) return '$serverBase/api/v1$str';
      return '$serverBase/api/v1/$str';
    }

    final sizes = ['250 ml', '350 ml', '450 ml'];
    final sugars = ['None', 'Less', 'Regular'];
    final unitPrice = pricePaise / 100;
    final totalPrice = unitPrice * quantity;
    final isDesktop = MediaQuery.sizeOf(context).width >= 800;

    Widget buildImageCard() => Stack(
          children: [
            Container(
              height: isDesktop ? 440 : 320,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: Colors.white,
                border: Border.all(color: Colors.grey.shade200),
              ),
              clipBehavior: Clip.antiAlias,
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      resolveImageUrl(imageUrl),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Center(
                        child:
                            Text(icon, style: const TextStyle(fontSize: 100)),
                      ),
                    )
                  : Center(
                      child: Text(icon, style: const TextStyle(fontSize: 100)),
                    ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: InkWell(
                onTap: () => setState(() => isFavorite = !isFavorite),
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black12,
                          blurRadius: 6,
                          offset: Offset(0, 2)),
                    ],
                  ),
                  child: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: isFavorite ? Colors.red : Colors.black87,
                    size: 22,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 16,
              left: 16,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xffF3E8DC),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Bestseller',
                  style: TextStyle(
                    color: Color(0xff4A2E1B),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        );

    Widget buildDetailsContent() => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Color(0xff2D150F),
                    ),
                  ),
                ),
                Text(
                  '₹${unitPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: Color(0xff6D0457),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.star, color: Color(0xffF5A623), size: 18),
                const SizedBox(width: 4),
                const Text(
                  '4.8',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(width: 4),
                Text(
                  '(120 reviews)',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                ),
                const SizedBox(width: 12),
                Container(height: 14, width: 1, color: Colors.grey.shade300),
                const SizedBox(width: 12),
                const Icon(Icons.access_time, color: Colors.grey, size: 16),
                const SizedBox(width: 4),
                const Text(
                  '5 min',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              description,
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade700,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 20),
            const Text(
              'Choose size',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Color(0xff2D150F),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: List.generate(sizes.length, (index) {
                final isSelected = selectedSizeIndex == index;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => selectedSizeIndex = index),
                    child: Container(
                      margin: EdgeInsets.only(
                          right: index < sizes.length - 1 ? 12 : 0),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color:
                            isSelected ? const Color(0xffF8EEEE) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xff6D0457)
                              : Colors.grey.shade300,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.local_cafe_outlined,
                                  size: 36, color: Color(0xff420037)),
                              const SizedBox(height: 8),
                              Text(
                                sizes[index],
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: isSelected
                                      ? const Color(0xff6D0457)
                                      : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          if (isSelected)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: Color(0xff6D0457),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.check,
                                    color: Colors.white, size: 12),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),
            const Text(
              'Sugar',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Color(0xff2D150F),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: List.generate(sugars.length, (index) {
                final isSelected = selectedSugarIndex == index;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => selectedSugarIndex = index),
                    child: Container(
                      margin: EdgeInsets.only(
                          right: index < sugars.length - 1 ? 12 : 0),
                      padding: const EdgeInsets.symmetric(
                          vertical: 14, horizontal: 12),
                      decoration: BoxDecoration(
                        color:
                            isSelected ? const Color(0xffF8EEEE) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xff6D0457)
                              : Colors.grey.shade300,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            sugars[index],
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: isSelected
                                  ? const Color(0xff6D0457)
                                  : Colors.black87,
                            ),
                          ),
                          if (isSelected) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.check,
                                color: Color(0xff6D0457), size: 16),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),
            Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: TextField(
                controller: noteController,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.edit_outlined, color: Colors.grey),
                  suffixIcon: Icon(Icons.chevron_right, color: Colors.grey),
                  hintText: 'Add a note',
                  border: InputBorder.none,
                  contentPadding:
                      EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                ),
              ),
            ),
            const SizedBox(height: 32),
            if (isDesktop) ...[
              buildActionRow(totalPrice, id, name),
            ],
          ],
        );

    return Scaffold(
      backgroundColor: const Color(0xffFEF8EE),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: AppBar(
          backgroundColor: const Color(0xffFEF8EE),
          foregroundColor: const Color(0xff2D150F),
          elevation: 1,
          title: Row(
            children: [
              TextButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Back to menu',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                style: TextButton.styleFrom(
                    foregroundColor: const Color(0xff2D150F)),
              ),
              const SizedBox(width: 16),
              if (isDesktop) ...[
                Expanded(
                  child: Text(
                    'Menu  /  $categoryName  /  $name',
                    style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                        fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: TextButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.shopping_bag_outlined,
                    color: Color(0xff2D150F), size: 20),
                label: Text(
                  'Cart (${widget.cartQuantity})',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xff2D150F),
                      fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(isDesktop ? 40 : 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: isDesktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: buildImageCard()),
                      const SizedBox(width: 40),
                      Expanded(flex: 6, child: buildDetailsContent()),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      buildImageCard(),
                      const SizedBox(height: 24),
                      buildDetailsContent(),
                    ],
                  ),
          ),
        ),
      ),
      bottomNavigationBar: isDesktop
          ? null
          : Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(child: buildActionRow(totalPrice, id, name)),
            ),
    );
  }
}
