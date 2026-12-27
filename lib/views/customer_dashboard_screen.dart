import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../market_theme.dart';
import '../database/database_helper.dart';
import 'welcome_screen.dart';
import 'product_details_screen.dart';
import 'customer_tracking_screen.dart';
import '../res/assets_res.dart';

class CustomerDashboardScreen extends StatefulWidget {
  const CustomerDashboardScreen({super.key, this.onSignOut});
  final VoidCallback? onSignOut;

  @override
  State<CustomerDashboardScreen> createState() =>
      _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  int currentIndex = 0;
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  final prefs = SharedPreferencesAsync();

  List<Map<String, dynamic>> catalog = [];
  List<Map<String, dynamic>> orders = [];
  List<String> apiCategories = [];
  List<Map<String, dynamic>> apiCategoryObjects = [];
  final cart = <String, int>{};
  final favorites = <String>{};
  final productsAnchor = GlobalKey();
  final search = TextEditingController();
  String category = 'All Categories';
  bool isPickup = true;
  int orderTabSelectedIndex = 0;
  String orderSearchQuery = '';
  int accountNavIndex = 0;
  String address = '';
  String userName = 'Priya Menon';
  String userEmail = 'priya@example.com';
  String userImage = '';
  bool isLoading = true;
  bool placingOrder = false;
  String? loadError;
  int selectedThemeIndex = 0;
  bool notifOrders = true;
  bool notifRewards = true;
  bool notifEmail = false;
  bool twoStepEnabled = false;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void showProducts({String? selectedCategory}) {
    setState(() {
      if (selectedCategory != null) {
        category = selectedCategory;
        search.clear();
      }
      currentIndex = 0;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = productsAnchor.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 250),
        );
      }
    });
  }

  Future<void> editAddress() async {
    String draft = address;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delivery address'),
        content: TextFormField(
          initialValue: address,
          maxLines: 3,
          onChanged: (value) => draft = value,
          decoration: const InputDecoration(
            labelText: 'Name, street, city and PIN',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, draft.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty || !mounted) return;
    await prefs.setString('baishakheemarket.demo.address', result);
    if (mounted) setState(() => address = result);
  }

  Future<void> placeDemoOrder() async {
    if (placingOrder || cart.isEmpty) return;
    if (address.isEmpty) {
      await editAddress();
      return;
    }
    setState(() => placingOrder = true);
    try {
      final orderId = List.generate(
        16,
        (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      await DatabaseHelper.instance.saveOrder({
        'orderId': orderId,
        'amount': totalPaise / 100,
        'paymentStatus': 'UNPAID',
        'paymentMode': 'CASH_ON_DELIVERY',
        'fulfillmentStatus': 'PLACED',
        'payerName': address.split('\n').first.split(',').first.trim(),
        'createdAt': DateTime.now().millisecondsSinceEpoch,
        'cartJson': jsonEncode(cart),
      });
      if (!mounted) return;
      setState(() {
        cart.clear();
        currentIndex = 2;
      });
      await loadData();
    } catch (_) {
      if (mounted) {
        Get.snackbar('Order could not be saved', 'Please try again.');
      }
    } finally {
      if (mounted) setState(() => placingOrder = false);
    }
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => isLoading = true);
    try {
      final cat = await DatabaseHelper.instance.getCatalog();
      final ord = await DatabaseHelper.instance.getOrders();
      List<String> fetchedCategories = [];
      List<Map<String, dynamic>> fetchedCategoryObjects = [];
      try {
        fetchedCategories = await DatabaseHelper.instance.getCategories();
        fetchedCategoryObjects =
            await DatabaseHelper.instance.getCategoryObjects();
      } catch (_) {}
      final savedAddress = await prefs.getString(
        'baishakheemarket.demo.address',
      );
      final name = await prefs.getString('baishakheemarket.user.name');
      final email = await prefs.getString('baishakheemarket.user.email');
      final image = await prefs.getString('baishakheemarket.user.image');
      if (!mounted) return;
      setState(() {
        catalog = cat;
        orders = ord
            .where(
              (row) =>
                  row['paymentMode'] == 'CASH_ON_DELIVERY' ||
                  row['paymentMode'] == 'UPI',
            )
            .toList();
        apiCategories = fetchedCategories;
        apiCategoryObjects = fetchedCategoryObjects;
        address = savedAddress ??
            '#204, Sapthagiri Apartments,\n7th Cross, HSR Layout,\nBengaluru, Karnataka - 560076';
        userName = name ?? 'Priya Menon';
        userEmail = email ?? 'priya@example.com';
        userImage = image ?? '';
        loadError = null;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loadError = 'Could not load local marketplace data.';
        isLoading = false;
      });
    }
  }

  int get subtotalPaise => catalog.fold(0, (total, product) {
        final qty = cart[product['id']] ?? 0;
        return total + qty * (product['pricePaise'] as int);
      });

  int get deliveryFee => 0; // Free delivery
  int get totalPaise => subtotalPaise + deliveryFee;

  void changeCart(String id, int delta) {
    if (placingOrder) return;
    setState(() {
      final qty = (cart[id] ?? 0) + delta;
      if (qty <= 0) {
        cart.remove(id);
      } else {
        cart[id] = qty;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      _buildShopTab(),
      _buildCartTab(),
      _buildOrdersTab(),
      _buildAccountTab(),
    ];

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: const Color(0xffFEF8EE),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: AppBar(
          backgroundColor: const Color(0xffFEF8EE),
          foregroundColor: const Color(0xff420037),
          elevation: 1,
          title: Row(
            children: [
              Image.asset(
                AssetsRes.BAISHAKHEEMARKET_PLUM_BAG_LOGO,
                height: 38,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: marketAccent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.shopping_bag,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
              if (MediaQuery.of(context).size.width >= 800)
                const SizedBox(width: 24),
              if (MediaQuery.of(context).size.width >= 800) ...[
                Expanded(
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xffFEF8EE),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: marketOutline),
                    ),
                    child: TextField(
                      controller: search,
                      onChanged: (_) => setState(() => currentIndex = 0),
                      decoration: const InputDecoration(
                        hintText: 'Search for groceries, milk, tea and more...',
                        hintStyle: TextStyle(fontSize: 14, color: Colors.grey),
                        prefixIcon: Icon(
                          Icons.search,
                          color: Colors.grey,
                          size: 20,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.sync),
              tooltip: 'Sync with API',
              onPressed: () async {
                await loadData();
                Get.snackbar(
                  'Synced',
                  'Latest catalog and categories updated from API.',
                );
              },
            ),
            if (MediaQuery.of(context).size.width >= 800) ...[
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: marketPrimary,
                        backgroundImage: userImage.isNotEmpty
                            ? NetworkImage(
                                userImage.startsWith('http')
                                    ? userImage
                                    : 'http://localhost:8080${userImage.startsWith('/') ? '' : '/'}$userImage',
                              )
                            : null,
                        child: userImage.isEmpty
                            ? Text(
                                userName.isNotEmpty
                                    ? userName.substring(0, 1).toUpperCase()
                                    : 'P',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Hi, $userName',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff6D0457),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                onPressed: () => setState(() => currentIndex = 1),
                icon: const Icon(Icons.shopping_cart, size: 18),
                label: Text(
                  'Cart (${cart.values.fold(0, (a, b) => a + b)})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : loadError != null
              ? Center(
                  child: TextButton(
                    onPressed: loadData,
                    child: Text('$loadError Retry'),
                  ),
                )
              : screens[currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) => setState(() => currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.storefront), label: 'Shop'),
          NavigationDestination(icon: Icon(Icons.shopping_cart), label: 'Cart'),
          NavigationDestination(
            icon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          NavigationDestination(icon: Icon(Icons.person), label: 'Account'),
        ],
      ),
    );
  }

  List<String> get categories {
    final set = <String>{'All Categories'};
    if (apiCategories.isNotEmpty) {
      set.addAll(apiCategories);
    }
    for (final p in catalog) {
      final cat = p['category']?.toString().trim();
      if (cat != null && cat.isNotEmpty) {
        set.add(cat);
      }
    }
    return set.toList();
  }

  Widget _buildShopTab() {
    final query = search.text.trim().toLowerCase();
    final visibleProducts = catalog.where((product) {
      bool matchesCategory = true;
      if (category != 'All Categories') {
        final prodCatName = product['categoryName']?.toString().trim() ?? '';
        final prodCategory = product['category']?.toString().trim() ?? '';
        final prodCategoryId = product['categoryId'];

        matchesCategory = false;
        if (prodCatName.toLowerCase() == category.toLowerCase() ||
            prodCategory.toLowerCase() == category.toLowerCase()) {
          matchesCategory = true;
        } else if (prodCategoryId != null) {
          final matchingObj = apiCategoryObjects.firstWhere(
            (c) => c['id'].toString() == prodCategoryId.toString(),
            orElse: () => {},
          );
          final matchName = matchingObj['name']?.toString() ?? '';
          if (matchName.toLowerCase() == category.toLowerCase()) {
            matchesCategory = true;
          }
        }
      }

      final prodCatStr = product['categoryName']?.toString() ??
          product['category']?.toString() ??
          '';
      return matchesCategory &&
          '${product['name']} ${product['unit']} $prodCatStr'
              .toLowerCase()
              .contains(query);
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (MediaQuery.sizeOf(context).width < 800)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: TextField(
                controller: search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search groceries',
                ),
              ),
            ),
          // Category Bar
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: categories.map((cat) => _catPill(cat)).toList(),
            ),
          ),
          const SizedBox(height: 24),
          // Hero Banner
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xff420037),
                  Color(0xff6D0457),
                  Color(0xff8C2C9A),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Your Everyday\nGrocery Store',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Groceries, Dairy, Tea & more delivered to your doorstep in India.',
                        style: TextStyle(color: Colors.white70, fontSize: 15),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: marketPrimary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                        ),
                        onPressed: () =>
                            showProducts(selectedCategory: 'Grocery'),
                        child: const Text(
                          'Shop Groceries →',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (MediaQuery.of(context).size.width >= 800) ...[
                  const Text('🥛🌾🍵', style: TextStyle(fontSize: 80)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 32),
          Row(
            key: productsAnchor,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'Grocery Essentials',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xff420037),
                  ),
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.sync,
                      size: 20,
                      color: Color(0xff6D0457),
                    ),
                    tooltip: 'Sync Categories & Catalog',
                    onPressed: () async {
                      await loadData();
                      Get.snackbar(
                        'Synced',
                        'Refreshed categories and catalog from API.',
                      );
                    },
                  ),
                  TextButton(
                    onPressed: () =>
                        showProducts(selectedCategory: 'All Categories'),
                    child: const Text(
                      'View All →',
                      style: TextStyle(
                        color: Color(0xff6D0457),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (visibleProducts.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No products match your search.'),
            ),
          // Products Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: MediaQuery.of(context).size.width >= 1200
                  ? 4
                  : (MediaQuery.of(context).size.width >= 800 ? 3 : 2),
              mainAxisExtent: 295,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: visibleProducts.length,
            itemBuilder: (context, index) {
              final p = visibleProducts[index];
              final id = p['id'] as String;
              final name = p['name'] as String;
              final unit = p['unit'] ?? '';
              final price = p['pricePaise'] as int;
              final icon = p['icon'] ?? '🛍️';
              final imageUrl =
                  p['imageUrl']?.toString() ?? p['imageUrls']?.toString() ?? '';
              final qty = cart[id] ?? 0;
              final isFav = favorites.contains(id);

              String resolveImageUrl(dynamic url) {
                if (url == null) return '';
                final str = url.toString().trim();
                if (str.isEmpty) return '';
                if (str.startsWith('http://') || str.startsWith('https://')) {
                  return str;
                }
                const serverBase = 'http://localhost:8080';
                if (str.startsWith('/api/v1')) return '$serverBase$str';
                if (str.startsWith('/')) return '$serverBase/api/v1$str';
                return '$serverBase/api/v1/$str';
              }

              return InkWell(
                onTap: () {
                  Get.to(() => ProductDetailsScreen(
                        product: p,
                        cartQuantity: qty,
                        onAddToCart: (productId, delta) {
                          setState(() {
                            final current = cart[productId] ?? 0;
                            final next = current + delta;
                            if (next <= 0) {
                              cart.remove(productId);
                            } else {
                              cart[productId] = next;
                            }
                          });
                        },
                        onBuyNow: (productId) {
                          setState(() {
                            currentIndex = 1;
                          });
                        },
                      ));
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: marketCardEdge),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(20),
                                ),
                                child: imageUrl.isNotEmpty
                                    ? Image.network(
                                        resolveImageUrl(imageUrl),
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Center(
                                          child: Text(icon,
                                              style: const TextStyle(
                                                  fontSize: 50)),
                                        ),
                                      )
                                    : Center(
                                        child: Text(icon,
                                            style:
                                                const TextStyle(fontSize: 50)),
                                      ),
                              ),
                            ),
                            Positioned(
                              top: 10,
                              left: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xffF3E8DC),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Bestseller',
                                  style: TextStyle(
                                    color: Color(0xff4A2E1B),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: InkWell(
                                onTap: () => setState(() {
                                  if (isFav) {
                                    favorites.remove(id);
                                  } else {
                                    favorites.add(id);
                                  }
                                }),
                                borderRadius: BorderRadius.circular(18),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isFav
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: isFav
                                        ? Colors.red
                                        : const Color(0xff4A2E1B),
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      color: Color(0xff2D150F),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.star,
                                      color: Color(0xffF5A623),
                                      size: 16,
                                    ),
                                    SizedBox(width: 2),
                                    Text(
                                      '4.8',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Color(0xff2D150F),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '$unit · 5 min',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '₹${money(price)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 18,
                                    color: Color(0xff2D150F),
                                  ),
                                ),
                                qty > 0
                                    ? Container(
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: const Color(0xffF8EEEE),
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          border: Border.all(
                                            color: const Color(0xff6D0457),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            InkWell(
                                              onTap: () => changeCart(id, -1),
                                              child: const Padding(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                ),
                                                child: Text(
                                                  '–',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xff6D0457),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '$qty',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xff6D0457),
                                              ),
                                            ),
                                            InkWell(
                                              onTap: () => changeCart(id, 1),
                                              child: const Padding(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                ),
                                                child: Text(
                                                  '+',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xff6D0457),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    : ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xff6D0457),
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 18,
                                            vertical: 8,
                                          ),
                                          elevation: 0,
                                        ),
                                        onPressed: () => changeCart(id, 1),
                                        child: const Text(
                                          '+ Add',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _catPill(String title) {
    final isSelected = category == title;
    return Container(
      margin: const EdgeInsets.only(right: 12),
      child: ChoiceChip(
        selected: isSelected,
        onSelected: (_) => setState(() => category = title),
        showCheckmark: false,
        selectedColor: marketPrimary,
        backgroundColor: marketBackground,
        label: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isSelected ? const Color(0xff6D0457) : Colors.grey.shade300,
          ),
        ),
      ),
    );
  }

  Widget _buildCartTab() {
    final totalItemsCount = cart.values.fold(0, (a, b) => a + b);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your cart',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Color(0xff2D150F),
                ),
              ),
              const SizedBox(height: 24),
              Flex(
                direction: MediaQuery.sizeOf(context).width >= 900
                    ? Axis.horizontal
                    : Axis.vertical,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 7,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        cart.isEmpty
                            ? Container(
                                padding: const EdgeInsets.all(48),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: marketCardEdge),
                                ),
                                child: const Center(
                                  child: Text(
                                    'Your cart is empty',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              )
                            : Column(
                                children: cart.entries.map((entry) {
                                  final p = catalog.firstWhere(
                                    (item) => item['id'] == entry.key,
                                    orElse: () => {
                                      'name': 'Item',
                                      'pricePaise': 0,
                                      'icon': '🛍️',
                                    },
                                  );
                                  final name = p['name'] as String;
                                  final unit = p['unit'] ?? '250 ml';
                                  final price = p['pricePaise'] as int;
                                  final icon = p['icon'] ?? '🛍️';
                                  final imageUrl = p['imageUrl']?.toString() ??
                                      p['imageUrls']?.toString() ??
                                      '';
                                  final qty = entry.value;
                                  final itemTotal = price * qty;

                                  String resolveImageUrl(dynamic url) {
                                    if (url == null) return '';
                                    final str = url.toString().trim();
                                    if (str.isEmpty) return '';
                                    if (str.startsWith('http://') ||
                                        str.startsWith('https://')) {
                                      return str;
                                    }
                                    const serverBase = 'http://localhost:8080';
                                    if (str.startsWith('/api/v1')) {
                                      return '$serverBase$str';
                                    }
                                    if (str.startsWith('/')) {
                                      return '$serverBase/api/v1$str';
                                    }
                                    return '$serverBase/api/v1/$str';
                                  }

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 20),
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: marketCardEdge),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.03),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          child: SizedBox(
                                            width: 90,
                                            height: 90,
                                            child: imageUrl.isNotEmpty
                                                ? Image.network(
                                                    resolveImageUrl(imageUrl),
                                                    fit: BoxFit.cover,
                                                    errorBuilder:
                                                        (_, __, ___) => Center(
                                                      child: Text(icon,
                                                          style:
                                                              const TextStyle(
                                                                  fontSize:
                                                                      40)),
                                                    ),
                                                  )
                                                : Center(
                                                    child: Text(icon,
                                                        style: const TextStyle(
                                                            fontSize: 40)),
                                                  ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 18,
                                                  color: Color(0xff2D150F),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '$unit · No sugar',
                                                style: TextStyle(
                                                  color: Colors.grey.shade600,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '₹${money(price)} each',
                                                style: TextStyle(
                                                  color: Colors.grey.shade700,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                              Row(
                                                children: [
                                                  InkWell(
                                                    onTap: () {},
                                                    child: const Row(
                                                      children: [
                                                        Icon(
                                                            Icons.edit_outlined,
                                                            size: 16,
                                                            color: Color(
                                                                0xff6D0457)),
                                                        SizedBox(width: 4),
                                                        Text(
                                                          'Edit',
                                                          style: TextStyle(
                                                            color: Color(
                                                                0xff6D0457),
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 13,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 16),
                                                  Container(
                                                      height: 14,
                                                      width: 1,
                                                      color:
                                                          Colors.grey.shade300),
                                                  const SizedBox(width: 16),
                                                  InkWell(
                                                    onTap: () => setState(() =>
                                                        cart.remove(entry.key)),
                                                    child: const Row(
                                                      children: [
                                                        Icon(
                                                            Icons
                                                                .delete_outline,
                                                            size: 16,
                                                            color: Colors.grey),
                                                        SizedBox(width: 4),
                                                        Text(
                                                          'Remove',
                                                          style: TextStyle(
                                                            color: Colors.grey,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 13,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              '₹${money(itemTotal)}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 20,
                                                color: Color(0xff6D0457),
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            Container(
                                              height: 38,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(18),
                                                border: Border.all(
                                                  color:
                                                      const Color(0xff6D0457),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  IconButton(
                                                    icon: const Icon(
                                                        Icons.remove,
                                                        size: 16,
                                                        color:
                                                            Color(0xff6D0457)),
                                                    onPressed: () => changeCart(
                                                        entry.key, -1),
                                                  ),
                                                  Text(
                                                    '$qty',
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 16,
                                                      color: Color(0xff6D0457),
                                                    ),
                                                  ),
                                                  IconButton(
                                                    icon: const Icon(Icons.add,
                                                        size: 16,
                                                        color:
                                                            Color(0xff6D0457)),
                                                    onPressed: () => changeCart(
                                                        entry.key, 1),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xff2D150F),
                            backgroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                vertical: 18, horizontal: 20),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(color: marketCardEdge),
                            ),
                            alignment: Alignment.centerLeft,
                          ),
                          onPressed: () => setState(() => currentIndex = 0),
                          icon: const Icon(Icons.add, color: Color(0xff6D0457)),
                          label: const Text(
                            'Add more items',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Color(0xff2D150F),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (MediaQuery.sizeOf(context).width >= 900)
                    const SizedBox(width: 32),
                  Expanded(
                    flex: 5,
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: marketCardEdge),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Order summary',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 22,
                              color: Color(0xff2D150F),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => isPickup = true),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                    decoration: BoxDecoration(
                                      color: isPickup
                                          ? const Color(0xffF8EEEE)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isPickup
                                            ? const Color(0xff6D0457)
                                            : Colors.grey.shade300,
                                        width: isPickup ? 2 : 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.storefront_outlined,
                                            size: 20,
                                            color: isPickup
                                                ? const Color(0xff6D0457)
                                                : Colors.grey.shade700),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Pickup',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: isPickup
                                                ? const Color(0xff6D0457)
                                                : Colors.grey.shade700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => isPickup = false),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                    decoration: BoxDecoration(
                                      color: !isPickup
                                          ? const Color(0xffF8EEEE)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: !isPickup
                                            ? const Color(0xff6D0457)
                                            : Colors.grey.shade300,
                                        width: !isPickup ? 2 : 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.delivery_dining_outlined,
                                            size: 20,
                                            color: !isPickup
                                                ? const Color(0xff6D0457)
                                                : Colors.grey.shade700),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Delivery',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: !isPickup
                                                ? const Color(0xff6D0457)
                                                : Colors.grey.shade700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.local_offer_outlined,
                                    color: Colors.grey, size: 20),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Apply coupon',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                                Icon(Icons.chevron_right, color: Colors.grey),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Subtotal ($totalItemsCount items)',
                                style: TextStyle(
                                    color: Colors.grey.shade700, fontSize: 15),
                              ),
                              Text(
                                '₹${money(subtotalPaise)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                isPickup ? 'Pickup' : 'Delivery',
                                style: TextStyle(
                                    color: Colors.grey.shade700, fontSize: 15),
                              ),
                              const Text(
                                'Free',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Color(0xff3B8D4C)),
                              ),
                            ],
                          ),
                          const Divider(height: 32),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total',
                                style: TextStyle(
                                    fontWeight: FontWeight.w900, fontSize: 20),
                              ),
                              Text(
                                '₹${money(totalPaise)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 24,
                                  color: Color(0xff6D0457),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff6D0457),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            onPressed: cart.isEmpty || placingOrder
                                ? null
                                : placeDemoOrder,
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Proceed to checkout',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Icon(Icons.arrow_forward, size: 18),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrdersTab() {
    final filteredOrders = orders.where((o) {
      final orderId = o['orderId']?.toString().toLowerCase() ?? '';
      final matchesSearch = orderId.contains(orderSearchQuery.toLowerCase());
      final status = (o['fulfillmentStatus'] ?? o['paymentStatus'])
              ?.toString()
              .toLowerCase() ??
          '';
      final matchesTab = switch (orderTabSelectedIndex) {
        0 => true, // All orders
        1 => status.contains('progress') ||
            status.contains('placed') ||
            status.contains('preparing'),
        2 => status.contains('completed') || status.contains('delivered'),
        3 => status.contains('cancelled'),
        _ => true,
      };
      return matchesSearch && matchesTab;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Order history',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Color(0xff2D150F),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 260,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: marketCardEdge),
                        ),
                        child: TextField(
                          onChanged: (val) =>
                              setState(() => orderSearchQuery = val),
                          decoration: const InputDecoration(
                            hintText: 'Search by order ID',
                            prefixIcon: Icon(Icons.search,
                                color: Colors.grey, size: 20),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: marketCardEdge),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.calendar_today_outlined,
                                size: 18, color: Colors.grey),
                            SizedBox(width: 8),
                            Text('Last 30 days',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 13)),
                            SizedBox(width: 8),
                            Icon(Icons.keyboard_arrow_down,
                                size: 18, color: Colors.grey),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  _orderTabItem('All orders', 0),
                  _orderTabItem('In progress', 1),
                  _orderTabItem('Completed', 2),
                  _orderTabItem('Cancelled', 3),
                ],
              ),
              const Divider(height: 1, thickness: 1, color: Color(0xffE5D8CC)),
              const SizedBox(height: 24),
              orders.isEmpty
                  ? Container(
                      padding: const EdgeInsets.all(48),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: marketCardEdge),
                      ),
                      child: const Center(
                        child: Text(
                          'No orders found',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                      ),
                    )
                  : filteredOrders.isEmpty
                      ? Container(
                          padding: const EdgeInsets.all(48),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: marketCardEdge),
                          ),
                          child: const Center(
                            child: Text(
                              'No matching orders found.',
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 16),
                            ),
                          ),
                        )
                      : Column(
                          children: filteredOrders.map((o) {
                            final orderId = o['orderId'] as String;
                            final amount = o['amount'] as num;
                            final mode = o['paymentMode']?.toString() ??
                                'CASH_ON_DELIVERY';
                            final isPickupMode = mode.contains('PICKUP') ||
                                !mode.contains('DELIVERY');
                            final status =
                                (o['fulfillmentStatus'] ?? o['paymentStatus'])
                                        ?.toString() ??
                                    'Preparing';

                            String dateStr = '15 Dec 2026, 3:10 PM';
                            if (o['createdAt'] is int) {
                              final dt = DateTime.fromMillisecondsSinceEpoch(
                                  o['createdAt'] as int);
                              dateStr =
                                  '${dt.day} ${_monthName(dt.month)} ${dt.year}, ${dt.hour % 12 == 0 ? 12 : dt.hour % 12}:${dt.minute.toString().padLeft(2, '0')} ${dt.hour >= 12 ? 'PM' : 'AM'}';
                            }

                            Color statusBg = const Color(0xffFEF3E2);
                            Color statusFg = const Color(0xffB45309);
                            IconData statusIcon = Icons.access_time;
                            if (status.toLowerCase().contains('completed') ||
                                status.toLowerCase().contains('delivered')) {
                              statusBg = const Color(0xffE6F4EA);
                              statusFg = const Color(0xff137333);
                              statusIcon = Icons.check_circle_outline;
                            } else if (status
                                .toLowerCase()
                                .contains('cancel')) {
                              statusBg = const Color(0xffFCE8E6);
                              statusFg = const Color(0xffC5221F);
                              statusIcon = Icons.cancel_outlined;
                            }

                            return Container(
                              margin: const EdgeInsets.only(bottom: 20),
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: marketCardEdge),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: SizedBox(
                                      width: 80,
                                      height: 80,
                                      child: catalog.isNotEmpty &&
                                              catalog.first['imageUrl'] != null
                                          ? Image.network(
                                              catalog.first['imageUrl']
                                                  .toString(),
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) =>
                                                  const Center(
                                                child: Text('☕',
                                                    style: TextStyle(
                                                        fontSize: 35)),
                                              ),
                                            )
                                          : const Center(
                                              child: Text('☕',
                                                  style:
                                                      TextStyle(fontSize: 35)),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 20),
                                  SizedBox(
                                    width: 180,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '#${orderId.substring(0, min(8, orderId.length))}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 18,
                                            color: Color(0xff2D150F),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          dateStr,
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                      height: 40,
                                      width: 1,
                                      color: Colors.grey.shade200),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    child: Row(
                                      children: [
                                        const Text(
                                          '2 × Americano',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: Color(0xff2D150F),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Row(
                                          children: [
                                            Icon(
                                              isPickupMode
                                                  ? Icons.storefront_outlined
                                                  : Icons
                                                      .delivery_dining_outlined,
                                              size: 16,
                                              color: Colors.grey.shade600,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              isPickupMode
                                                  ? 'Pickup'
                                                  : 'Delivery',
                                              style: TextStyle(
                                                color: Colors.grey.shade700,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: statusBg,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(statusIcon,
                                            size: 16, color: statusFg),
                                        const SizedBox(width: 6),
                                        Text(
                                          status,
                                          style: TextStyle(
                                            color: statusFg,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 32),
                                  Text(
                                    '₹${amount.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 20,
                                      color: Color(0xff6D0457),
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xff6D0457),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 20, vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      elevation: 0,
                                    ),
                                    onPressed: () {},
                                    child: const Text(
                                      'View details',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Showing 1–${filteredOrders.length} of ${orders.length} orders',
                    style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                        fontWeight: FontWeight.w500),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () {},
                      ),
                      ...List.generate(4, (i) {
                        final pageNum = i + 1;
                        final isSelected = pageNum == 1;
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xff6D0457)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$pageNum',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isSelected ? Colors.white : Colors.black87,
                            ),
                          ),
                        );
                      }),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () {},
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _orderTabItem(String title, int index) {
    final isSelected = orderTabSelectedIndex == index;
    return InkWell(
      onTap: () => setState(() => orderTabSelectedIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? const Color(0xff6D0457) : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: isSelected ? const Color(0xff6D0457) : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }

  String _monthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return months[month - 1];
  }

  Widget _buildAccountTab() {
    final initials = userName.isNotEmpty
        ? userName
            .split(' ')
            .map((e) => e.isNotEmpty ? e[0] : '')
            .take(2)
            .join()
            .toUpperCase()
        : 'AS';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'My account',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Color(0xff2D150F),
                ),
              ),
              const SizedBox(height: 24),
              Flex(
                direction: MediaQuery.sizeOf(context).width >= 900
                    ? Axis.horizontal
                    : Axis.vertical,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: marketCardEdge),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: const Color(0xffF8EEEE),
                                child: Text(
                                  initials,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 18,
                                    color: Color(0xff6D0457),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      userName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                        color: Color(0xff2D150F),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Member since 2025',
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          const Divider(height: 1, color: Color(0xffE5D8CC)),
                          const SizedBox(height: 16),
                          _accountNavItem(Icons.home_outlined, 'Overview', 0),
                          _accountNavItem(Icons.calendar_today_outlined,
                              'Order history', 1),
                          _accountNavItem(
                              Icons.favorite_border, 'Favourites', 2),
                          _accountNavItem(
                              Icons.location_on_outlined, 'Saved addresses', 3),
                          _accountNavItem(
                              Icons.credit_card_outlined, 'Payment methods', 4),
                          _accountNavItem(
                              Icons.card_giftcard_outlined, 'Rewards', 5),
                          _accountNavItem(Icons.local_offer_outlined,
                              'Coupons & offers', 6),
                          _accountNavItem(
                              Icons.help_outline, 'Help & support', 7),
                          _accountNavItem(
                              Icons.settings_outlined, 'Settings', 8),
                          const SizedBox(height: 16),
                          const Divider(height: 1, color: Color(0xffE5D8CC)),
                          const SizedBox(height: 16),
                          InkWell(
                            onTap: () {
                              if (widget.onSignOut != null) {
                                widget.onSignOut!();
                              } else {
                                Get.offAll(() => const WelcomeScreen());
                              }
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12, horizontal: 8),
                              child: Row(
                                children: [
                                  const Icon(Icons.logout,
                                      color: Colors.grey, size: 20),
                                  const SizedBox(width: 14),
                                  const Text(
                                    'Sign out',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (MediaQuery.sizeOf(context).width >= 900)
                    const SizedBox(width: 32),
                  Expanded(
                    flex: 8,
                    child: _buildAccountContentArea(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccountContentArea() {
    switch (accountNavIndex) {
      case 1:
        return _buildOrdersTabContentOnly();
      case 2:
        return _buildFavouritesContent();
      case 3:
        return _buildSavedAddressesContent();
      case 4:
        return _buildPaymentMethodsContent();
      case 5:
        return _buildRewardsContent();
      case 6:
        return _buildCouponsContent();
      case 7:
        return _buildHelpSupportContent();
      case 8:
        return _buildSettingsContent();
      case 0:
      default:
        return _buildOverviewContent();
    }
  }

  Widget _buildOverviewContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: marketCardEdge),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Personal details',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                      color: Color(0xff2D150F),
                    ),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xff6D0457),
                      side: const BorderSide(color: Color(0xff6D0457)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                    ),
                    onPressed: editAddress,
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit profile',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.person_outline,
                            color: Colors.grey.shade600, size: 22),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Full name',
                                style: TextStyle(
                                    color: Colors.grey.shade600, fontSize: 12)),
                            const SizedBox(height: 2),
                            Text(userName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Color(0xff2D150F))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.mail_outline,
                            color: Colors.grey.shade600, size: 22),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Email',
                                style: TextStyle(
                                    color: Colors.grey.shade600, fontSize: 12)),
                            const SizedBox(height: 2),
                            Text(userEmail,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Color(0xff2D150F))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.phone_iphone_outlined,
                            color: Colors.grey.shade600, size: 22),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Mobile',
                                style: TextStyle(
                                    color: Colors.grey.shade600, fontSize: 12)),
                            const SizedBox(height: 2),
                            const Text('+91 ••••• •••321',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Color(0xff2D150F))),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xff420037), Color(0xff6D0457)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.coffee, color: Colors.white, size: 22),
                        SizedBox(width: 8),
                        Text(
                          'Coffee rewards',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '80 points',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 32,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: 0.8,
                        backgroundColor: Colors.white24,
                        valueColor:
                            const AlwaysStoppedAnimation<Color>(Colors.white),
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '20 more points for a free coffee.',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        const Text(
                          '80%',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: marketCardEdge),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_on_outlined,
                            color: Colors.grey.shade700, size: 22),
                        const SizedBox(width: 8),
                        const Text(
                          'Saved address',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            color: Color(0xff2D150F),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Text(
                          'Home',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Color(0xff2D150F)),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xffFCE8E6),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Default',
                            style: TextStyle(
                                color: Color(0xffC5221F),
                                fontWeight: FontWeight.bold,
                                fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      address.isNotEmpty ? address : '24 Park Road, Jamshedpur',
                      style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 14,
                          height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: editAddress,
                      child: const Row(
                        children: [
                          Text(
                            'Manage addresses',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Color(0xff6D0457),
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.arrow_forward,
                              size: 16, color: Color(0xff6D0457)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: marketCardEdge),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recent order',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                      color: Color(0xff2D150F),
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff6D0457),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    onPressed: () =>
                        Get.to(() => const CustomerTrackingScreen()),
                    child: const Text('Track order',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              orders.isEmpty
                  ? const Text('No recent orders',
                      style: TextStyle(color: Colors.grey))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: SizedBox(
                                width: 60,
                                height: 60,
                                child: catalog.isNotEmpty &&
                                        catalog.first['imageUrl'] != null
                                    ? Image.network(
                                        catalog.first['imageUrl'].toString(),
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Center(
                                                child: Text('☕',
                                                    style: TextStyle(
                                                        fontSize: 28))),
                                      )
                                    : const Center(
                                        child: Text('☕',
                                            style: TextStyle(fontSize: 28))),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '#${orders.first['orderId'].toString().substring(0, min(8, orders.first['orderId'].toString().length))} · 2 × Americano',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                      color: Color(0xff2D150F),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(Icons.storefront_outlined,
                                          size: 16,
                                          color: Colors.grey.shade600),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Pickup · ₹7.60',
                                        style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Column(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: const BoxDecoration(
                                    color: Color(0xff6D0457),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.check,
                                      color: Colors.white, size: 16),
                                ),
                                const SizedBox(height: 6),
                                const Text('Placed',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Color(0xff2D150F))),
                                const SizedBox(height: 2),
                                Text('15 Dec, 10:24 AM',
                                    style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 11)),
                              ],
                            ),
                            Expanded(
                              child: Container(
                                height: 3,
                                color: const Color(0xff6D0457),
                                margin: const EdgeInsets.only(bottom: 24),
                              ),
                            ),
                            Column(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: const Color(0xff6D0457),
                                        width: 3),
                                  ),
                                  child: Center(
                                    child: Container(
                                      width: 12,
                                      height: 12,
                                      decoration: const BoxDecoration(
                                        color: Color(0xff6D0457),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text('Preparing',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Color(0xff6D0457))),
                                const SizedBox(height: 2),
                                Text('In progress',
                                    style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 11)),
                              ],
                            ),
                            Expanded(
                              child: Container(
                                height: 3,
                                color: Colors.grey.shade300,
                                margin: const EdgeInsets.only(bottom: 24),
                              ),
                            ),
                            Column(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.grey.shade300, width: 3),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text('Ready',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Colors.grey.shade600)),
                                const SizedBox(height: 2),
                                Text('Estimated 10:35 AM',
                                    style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 11)),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOrdersTabContentOnly() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: marketCardEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Order History',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
          const SizedBox(height: 16),
          orders.isEmpty
              ? const Text('No orders found')
              : Column(
                  children: orders
                      .map((o) => ListTile(
                            leading: const Icon(Icons.receipt_long,
                                color: Color(0xff6D0457)),
                            title: Text('Order #${o['orderId']}'),
                            subtitle: Text(
                                'Status: ${o['fulfillmentStatus'] ?? o['paymentStatus']}'),
                            trailing: Text('₹${o['amount']}'),
                          ))
                      .toList(),
                ),
        ],
      ),
    );
  }

  Widget _buildFavouritesContent() {
    final favList = catalog.where((p) => favorites.contains(p['id'])).toList();
    final displayFavs = favList.isNotEmpty ? favList : catalog.take(6).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Text(
                  'Favourite products',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 24,
                    color: Color(0xff2D150F),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${displayFavs.length} items',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: marketCardEdge),
              ),
              child: const Row(
                children: [
                  Text('Recently saved',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Color(0xff2D150F))),
                  SizedBox(width: 8),
                  Icon(Icons.keyboard_arrow_down, size: 18, color: Colors.grey),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        displayFavs.isEmpty
            ? Container(
                padding: const EdgeInsets.all(48),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: marketCardEdge),
                ),
                child: const Center(
                  child: Text(
                    'No favourite items yet. Tap the heart icon on any product to save it here.',
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                ),
              )
            : GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: MediaQuery.sizeOf(context).width >= 1200
                      ? 3
                      : (MediaQuery.sizeOf(context).width >= 900 ? 2 : 1),
                  mainAxisExtent: 290,
                  crossAxisSpacing: 20,
                  mainAxisSpacing: 20,
                ),
                itemCount: displayFavs.length,
                itemBuilder: (context, index) {
                  final p = displayFavs[index];
                  final id = p['id']?.toString() ?? 'p$index';
                  final name = p['name']?.toString() ?? 'Coffee';
                  final unit = p['unit']?.toString() ?? '350 ml';
                  final price =
                      p['pricePaise'] is int ? p['pricePaise'] as int : 380;
                  final icon = p['icon']?.toString() ?? '☕️';
                  final imageUrl = p['imageUrl']?.toString() ??
                      p['imageUrls']?.toString() ??
                      '';
                  final qty = cart[id] ?? 0;

                  String resolveImageUrl(dynamic url) {
                    if (url == null) return '';
                    final str = url.toString().trim();
                    if (str.isEmpty) return '';
                    if (str.startsWith('http://') ||
                        str.startsWith('https://')) {
                      return str;
                    }
                    const serverBase = 'http://localhost:8080';
                    if (str.startsWith('/api/v1')) return '$serverBase$str';
                    if (str.startsWith('/')) return '$serverBase/api/v1$str';
                    return '$serverBase/api/v1/$str';
                  }

                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: marketCardEdge),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: ClipRRect(
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(20)),
                                  child: imageUrl.isNotEmpty
                                      ? Image.network(
                                          resolveImageUrl(imageUrl),
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Center(
                                            child: Text(icon,
                                                style: const TextStyle(
                                                    fontSize: 50)),
                                          ),
                                        )
                                      : Center(
                                          child: Text(icon,
                                              style: const TextStyle(
                                                  fontSize: 50)),
                                        ),
                                ),
                              ),
                              Positioned(
                                top: 12,
                                right: 12,
                                child: InkWell(
                                  onTap: () => setState(() {
                                    if (favorites.contains(id)) {
                                      favorites.remove(id);
                                    } else {
                                      favorites.add(id);
                                    }
                                  }),
                                  borderRadius: BorderRadius.circular(18),
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.favorite,
                                      color: Color(0xff6D0457),
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  color: Color(0xff2D150F),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                unit,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '₹${money(price)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 18,
                                      color: Color(0xff2D150F),
                                    ),
                                  ),
                                  qty > 0
                                      ? Container(
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: const Color(0xffF8EEEE),
                                            borderRadius:
                                                BorderRadius.circular(18),
                                            border: Border.all(
                                                color: const Color(0xff6D0457)),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                icon: const Icon(Icons.remove,
                                                    size: 14,
                                                    color: Color(0xff6D0457)),
                                                onPressed: () =>
                                                    changeCart(id, -1),
                                              ),
                                              Text(
                                                '$qty',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xff6D0457),
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.add,
                                                    size: 14,
                                                    color: Color(0xff6D0457)),
                                                onPressed: () =>
                                                    changeCart(id, 1),
                                              ),
                                            ],
                                          ),
                                        )
                                      : ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                const Color(0xff6D0457),
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 20, vertical: 10),
                                            elevation: 0,
                                          ),
                                          onPressed: () => changeCart(id, 1),
                                          child: const Text(
                                            '+ Add',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ],
    );
  }

  Widget _buildSavedAddressesContent() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: marketCardEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Saved Addresses',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.location_on, color: Color(0xff6D0457)),
            title: const Text('Home (Default)'),
            subtitle:
                Text(address.isNotEmpty ? address : '24 Park Road, Jamshedpur'),
            trailing:
                TextButton(onPressed: editAddress, child: const Text('Edit')),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodsContent() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: marketCardEdge),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Payment Methods',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
          SizedBox(height: 16),
          ListTile(
            leading: Icon(Icons.phone_android, color: Color(0xff6D0457)),
            title: Text('Cash on Delivery'),
            subtitle: Text('Pay with cash when your order arrives'),
          ),
          Divider(),
          ListTile(
            leading: Icon(Icons.qr_code, color: Color(0xff6D0457)),
            title: Text('UPI / Google Pay / PhonePe'),
            subtitle: Text('Instant digital payments'),
          ),
        ],
      ),
    );
  }

  Widget _buildRewardsContent() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: marketCardEdge),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Rewards & Loyalty',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
          SizedBox(height: 16),
          Text(
              'You have 80 Coffee Rewards points. Earn 20 more points to unlock a free coffee!',
              style: TextStyle(fontSize: 15)),
        ],
      ),
    );
  }

  Widget _buildCouponsContent() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: marketCardEdge),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Coupons & Offers',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
          SizedBox(height: 16),
          ListTile(
            leading: Icon(Icons.local_offer, color: Color(0xff6D0457)),
            title: Text('WELCOME50'),
            subtitle: Text('50% off on your first order'),
          ),
          Divider(),
          ListTile(
            leading: Icon(Icons.local_offer, color: Color(0xff6D0457)),
            title: Text('COFFEEFREE'),
            subtitle: Text('Free coffee on 100 loyalty points'),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpSupportContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Help & support',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 32,
                color: Color(0xff2D150F),
              ),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xff6D0457),
                side: const BorderSide(color: Color(0xff6D0457)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onPressed: () => Get.snackbar(
                  'My Tickets', 'You have no open support tickets.'),
              icon: const Icon(Icons.confirmation_number_outlined, size: 16),
              label: const Text('My tickets',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xff420037), Color(0xff6D0457)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'How can we help?',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 26,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const TextField(
                  decoration: InputDecoration(
                    hintText: 'Search help articles',
                    hintStyle: TextStyle(color: Colors.grey, fontSize: 15),
                    prefixIcon: Icon(Icons.search, color: Colors.grey),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: marketCardEdge),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 60,
                  height: 60,
                  child: catalog.isNotEmpty && catalog.first['imageUrl'] != null
                      ? Image.network(
                          catalog.first['imageUrl'].toString(),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(
                              child: Text('☕', style: TextStyle(fontSize: 28))),
                        )
                      : const Center(
                          child: Text('☕', style: TextStyle(fontSize: 28))),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      orders.isNotEmpty
                          ? 'Order #${orders.first['orderId'].toString().substring(0, min(8, orders.first['orderId'].toString().length))} · 2 × Americano'
                          : 'Order #1048 · 2 × Americano',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: Color(0xff2D150F),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pickup · Preparing',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff6D0457),
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                onPressed: () => Get.snackbar(
                    'Order Help', 'Connecting to support for order #1048...'),
                child: const Text('Get order help',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
                child: _helpCatCard(Icons.shopping_cart_outlined, 'Orders')),
            const SizedBox(width: 16),
            Expanded(
                child: _helpCatCard(Icons.credit_card_outlined, 'Payments')),
            const SizedBox(width: 16),
            Expanded(child: _helpCatCard(Icons.currency_rupee, 'Refunds')),
            const SizedBox(width: 16),
            Expanded(child: _helpCatCard(Icons.person_outline, 'Account')),
          ],
        ),
        const SizedBox(height: 24),
        Flex(
          direction: MediaQuery.sizeOf(context).width >= 900
              ? Axis.horizontal
              : Axis.vertical,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 7,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: marketCardEdge),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Frequently asked questions',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                        color: Color(0xff2D150F),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _faqItem('Where is my order?'),
                    const Divider(height: 1, color: Color(0xffE5D8CC)),
                    _faqItem('Can I change my pickup time?'),
                    const Divider(height: 1, color: Color(0xffE5D8CC)),
                    _faqItem('How do I request a refund?'),
                  ],
                ),
              ),
            ),
            if (MediaQuery.sizeOf(context).width >= 900)
              const SizedBox(width: 24),
            if (MediaQuery.sizeOf(context).width < 900)
              const SizedBox(height: 24),
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: marketCardEdge),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Contact support',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                        color: Color(0xff2D150F),
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff6D0457),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () =>
                          Get.snackbar('Live Chat', 'Opening support chat...'),
                      icon: const Icon(Icons.chat_bubble_outline, size: 18),
                      label: const Text('Start chat',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xff6D0457),
                        side: const BorderSide(color: Color(0xff6D0457)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => Get.snackbar(
                          'Email Support', 'Drafting support email...'),
                      icon: const Icon(Icons.mail_outline, size: 18),
                      label: const Text('Email support',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _helpCatCard(IconData icon, String title) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: marketCardEdge),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xff6D0457), size: 28),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Color(0xff2D150F),
            ),
          ),
        ],
      ),
    );
  }

  Widget _faqItem(String question) {
    return ExpansionTile(
      title: Text(
        question,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 15,
          color: Color(0xff2D150F),
        ),
      ),
      trailing: const Icon(Icons.keyboard_arrow_down, color: Color(0xff6D0457)),
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 12),
      children: [
        Text(
          'You can check your live order tracking timeline in the Orders or Overview tab, or tap "Get order help" above for instant assistance.',
          style:
              TextStyle(color: Colors.grey.shade600, fontSize: 14, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildSettingsContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Settings',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 32,
            color: Color(0xff2D150F),
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: marketCardEdge),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.layers_outlined,
                      color: Color(0xff6D0457), size: 22),
                  SizedBox(width: 10),
                  Text(
                    'Theme',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: Color(0xff2D150F),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                      child: _themeCard(0, 'Light', Icons.wb_sunny_outlined)),
                  const SizedBox(width: 16),
                  Expanded(
                      child: _themeCard(1, 'Dark', Icons.nightlight_outlined)),
                  const SizedBox(width: 16),
                  Expanded(
                      child: _themeCard(
                          2, 'System', Icons.desktop_windows_outlined)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Flex(
          direction: MediaQuery.sizeOf(context).width >= 900
              ? Axis.horizontal
              : Axis.vertical,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: marketCardEdge),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.security_outlined,
                            color: Color(0xff6D0457), size: 22),
                        SizedBox(width: 10),
                        Text(
                          'Privacy & security',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            color: Color(0xff2D150F),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Change password',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xff6D0457),
                            side: const BorderSide(color: Color(0xff6D0457)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 8),
                          ),
                          onPressed: () => Get.snackbar(
                              'Change Password', 'Password reset email sent.'),
                          child: const Text('Change',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Two-step verification',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(twoStepEnabled ? 'On' : 'Off',
                                  style: TextStyle(
                                      color: Colors.grey.shade700,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12)),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xff6D0457),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                elevation: 0,
                              ),
                              onPressed: () => setState(
                                  () => twoStepEnabled = !twoStepEnabled),
                              child: Text(twoStepEnabled ? 'Disable' : 'Enable',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Signed-in devices',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                        InkWell(
                          onTap: () => Get.snackbar('Devices',
                              'You are signed in on 2 active devices (Windows PC & Android Phone).'),
                          child: const Row(
                            children: [
                              Text('2 devices',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xff6D0457),
                                      fontSize: 14)),
                              SizedBox(width: 4),
                              Icon(Icons.chevron_right,
                                  size: 18, color: Color(0xff6D0457)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (MediaQuery.sizeOf(context).width >= 900)
              const SizedBox(width: 24),
            if (MediaQuery.sizeOf(context).width < 900)
              const SizedBox(height: 24),
            Expanded(
              flex: 6,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: marketCardEdge),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.notifications_outlined,
                            color: Color(0xff6D0457), size: 22),
                        SizedBox(width: 10),
                        Text(
                          'Notification preferences',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            color: Color(0xff2D150F),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SwitchListTile(
                      title: const Text('Order updates',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      value: notifOrders,
                      onChanged: (v) => setState(() => notifOrders = v),
                      activeColor: const Color(0xff6D0457),
                      contentPadding: EdgeInsets.zero,
                    ),
                    const Divider(height: 12),
                    SwitchListTile(
                      title: const Text('Rewards & offers',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      value: notifRewards,
                      onChanged: (v) => setState(() => notifRewards = v),
                      activeColor: const Color(0xff6D0457),
                      contentPadding: EdgeInsets.zero,
                    ),
                    const Divider(height: 12),
                    SwitchListTile(
                      title: const Text('Email newsletter',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      value: notifEmail,
                      onChanged: (v) => setState(() => notifEmail = v),
                      activeColor: const Color(0xff6D0457),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: marketCardEdge),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.tune, color: Color(0xff6D0457), size: 22),
              const SizedBox(width: 10),
              const Text(
                'App preferences',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: Color(0xff2D150F),
                ),
              ),
              const Spacer(),
              const Text('Language',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.grey)),
              const SizedBox(width: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: marketCardEdge),
                ),
                child: const Row(
                  children: [
                    Text('English',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    SizedBox(width: 8),
                    Icon(Icons.keyboard_arrow_down,
                        size: 18, color: Colors.grey),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              const Text('Default order type',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.grey)),
              const SizedBox(width: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: marketCardEdge),
                ),
                child: const Row(
                  children: [
                    Text('Pickup',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    SizedBox(width: 8),
                    Icon(Icons.keyboard_arrow_down,
                        size: 18, color: Colors.grey),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: marketCardEdge),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Account actions',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: Color(0xff2D150F),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xff6D0457),
                      side: const BorderSide(color: Color(0xff6D0457)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                    ),
                    onPressed: () {
                      if (widget.onSignOut != null) {
                        widget.onSignOut!();
                      } else {
                        Get.offAll(() => const WelcomeScreen());
                      }
                    },
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text('Sign out',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                  Row(
                    children: [
                      const Text(
                        'Permanently remove your account and data.',
                        style: TextStyle(
                            color: Colors.grey,
                            fontSize: 13,
                            fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(width: 16),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xffC5221F),
                          side: const BorderSide(color: Color(0xffC5221F)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 12),
                        ),
                        onPressed: () => Get.defaultDialog(
                          title: 'Delete Account',
                          middleText:
                              'Are you sure you want to permanently delete your account?',
                          textConfirm: 'Delete',
                          confirmTextColor: Colors.white,
                          onConfirm: () =>
                              Get.offAll(() => const WelcomeScreen()),
                        ),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Delete account',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _themeCard(int index, String title, IconData icon) {
    final isSelected = selectedThemeIndex == index;
    return GestureDetector(
      onTap: () => setState(() => selectedThemeIndex = index),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xff6D0457) : marketCardEdge,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                            color: Colors.red, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                            color: Colors.amber, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                            color: Colors.green, shape: BoxShape.circle)),
                  ],
                ),
                if (isSelected)
                  Container(
                    width: 20,
                    height: 20,
                    decoration: const BoxDecoration(
                      color: Color(0xff6D0457),
                      shape: BoxShape.circle,
                    ),
                    child:
                        const Icon(Icons.check, color: Colors.white, size: 12),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Icon(icon,
                color:
                    isSelected ? const Color(0xff6D0457) : Colors.grey.shade600,
                size: 28),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: isSelected ? const Color(0xff6D0457) : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _accountNavItem(IconData icon, String title, int index,
      {VoidCallback? onTap}) {
    final isSelected = accountNavIndex == index;
    return InkWell(
      onTap: () {
        setState(() => accountNavIndex = index);
        if (onTap != null) onTap();
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xffF8EEEE) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color:
                  isSelected ? const Color(0xff6D0457) : Colors.grey.shade700,
              size: 20,
            ),
            const SizedBox(width: 14),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: isSelected ? const Color(0xff6D0457) : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
