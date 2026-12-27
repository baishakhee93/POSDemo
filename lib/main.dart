import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show sqfliteFfiInit, databaseFactoryFfi;
import 'api/ipypos_api.dart';
import 'database/database_helper.dart';
import 'market_theme.dart';
import 'views/welcome_screen.dart';
import 'views/super_admin_screen.dart';
import 'views/portal_access_screen.dart';
import 'repositories/portal_accounts.dart';
import 'views/vendor_store_setup_screen.dart';
import 'views/customer_dashboard_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb &&
      const {
        TargetPlatform.windows,
        TargetPlatform.linux,
        TargetPlatform.macOS,
      }.contains(defaultTargetPlatform)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  await ApiClient.instance.init();
  runApp(const BaishakheeMarketApp());
}

class BaishakheeMarketApp extends StatelessWidget {
  const BaishakheeMarketApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'BaishakheeMarket',
      debugShowCheckedModeBanner: false,
      theme: marketTheme(),
      initialRoute: '/welcome',
      unknownRoute: GetPage(
        name: '/not-found',
        page: () => const WelcomeScreen(),
      ),
      getPages: [
        GetPage(name: '/', page: () => const WelcomeScreen()),
        GetPage(name: '/welcome', page: () => const WelcomeScreen()),
        GetPage(
            name: '/admin',
            page: () => PortalAccessScreen(
                role: PortalRole.admin,
                portal: (signOut) => SuperAdminScreen(onSignOut: signOut))),
        GetPage(
            name: '/vendor',
            page: () => PortalAccessScreen(
                role: PortalRole.vendor,
                portal: (signOut) => VendorDashboardHub(onSignOut: signOut))),
        GetPage(
            name: '/account',
            page: () => PortalAccessScreen(
                role: PortalRole.customer,
                portal: (signOut) =>
                    CustomerDashboardScreen(onSignOut: signOut))),
      ],
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final prefs = SharedPreferencesAsync();
  final cart = <String, int>{};
  List<Json> products = [];
  String searchQuery = '';
  String? orderId;
  Json? receipt;
  bool busy = true;
  bool showCart = true;
  String? message;

  @override
  void initState() {
    super.initState();
    load();
  }

  int get subtotalPaise => products.fold(0, (total, product) {
        final qty = cart[product['id']] ?? 0;
        return total + qty * (product['pricePaise'] as int);
      });

  int get gstPaise => (subtotalPaise * 0.018).round(); // 1.8% Demo GST
  int get totalPaise => subtotalPaise + gstPaise;

  Future<void> load() async {
    await run(() async {
      final saved = await prefs.getString(pendingKey);
      if (saved != null && orderId == null) {
        final attempt = jsonDecode(saved) as Json;
        orderId = attempt['id'] as String;
        cart.addAll(Map<String, int>.from(attempt['cart'] as Map));
      }

      final catalogList = await DatabaseHelper.instance.getCatalog();
      products = catalogList.map((e) => Map<String, dynamic>.from(e)).toList();
    });
  }

  Future<void> run(Future<void> Function() work) async {
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await work();
    } catch (error) {
      message = error.toString();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<String> retrieveCustomerName() async {
    final savedName = await prefs.getString('bishakhee.customer.name');
    if (savedName != null && savedName.trim().isNotEmpty) {
      return savedName.trim();
    }
    return 'Priya Menon';
  }

  void showPaymentMethodSelector() async {
    final customerName = await retrieveCustomerName();
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Select Payment Method',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xff6D0457),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Customer: $customerName',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            _paymentOptionTile(
              icon: Icons.money,
              title: 'Cash',
              subtitle: 'Record a local cash sale after collecting payment',
              onTap: () {
                Navigator.pop(sheetContext);
                openCheckout(paymentMode: 'CASH', retrievedName: customerName);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _paymentOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xffFEF8EE),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xffF8EEEE),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: const Color(0xff6D0457), size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Future<void> openCheckout({
    String paymentMode = 'CASH',
    required String retrievedName,
  }) async {
    await run(() async {
      receipt = null;
      orderId ??= List.generate(
        16,
        (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      await prefs.setString(
        pendingKey,
        jsonEncode({'id': orderId, 'cart': cart, 'payerName': retrievedName}),
      );

      final currentOrderId = orderId!;
      final amountVal = totalPaise / 100;

      await applyPayment(
        {
          'state': 'PAID',
          'orderId': currentOrderId,
          'amount': amountVal.toStringAsFixed(2),
          'txnId': 'TXN_${DateTime.now().millisecondsSinceEpoch}',
          'mode': paymentMode,
        },
        paymentMode,
        retrievedName,
      );
    });
  }

  Future<void> applyPayment(
    Json payment,
    String paymentMode,
    String payerName,
  ) async {
    final status = payment['state'] as String;
    final oId = payment['orderId'] as String;
    final amt =
        double.tryParse(payment['amount'].toString()) ?? (totalPaise / 100);
    final txnId = payment['txnId'] as String? ?? 'TXN_LOCAL';

    if (status == 'PAID') {
      receipt = {...payment, 'payerName': payerName};
      await DatabaseHelper.instance.saveOrder({
        'orderId': oId,
        'amount': amt,
        'paymentStatus': 'PAID',
        'paytmTransactionId': txnId,
        'paymentMode': paymentMode,
        'payerName': payerName,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
        'cartJson': jsonEncode(cart),
      });

      await prefs.remove(pendingKey);
      orderId = null;
      cart.clear();
    } else {
      message = 'Payment failed or pending.';
      await prefs.remove(pendingKey);
      orderId = null;
    }
  }

  void change(String id, int delta) {
    final quantity = (cart[id] ?? 0) + delta;
    setState(() {
      receipt = null;
      if (quantity <= 0) {
        cart.remove(id);
      } else {
        cart[id] = quantity;
      }
    });
  }

  void clearCart() {
    setState(() {
      cart.clear();
      receipt = null;
    });
  }

  void openOrderHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const OrderHistoryScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width >= 800;

    return Scaffold(
      backgroundColor: const Color(0xffFEF8EE),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: AppBar(
          backgroundColor: const Color(0xffFEF8EE),
          foregroundColor: const Color(0xff420037),
          elevation: 1,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xff6D0457),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.shopping_bag,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BaishakheeMarket',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xff420037),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Vendor POS – Physical Register',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.history, size: 24),
              tooltip: 'Order History',
              onPressed: openOrderHistory,
            ),
            if (isTablet) ...[
              IconButton(
                icon: Icon(
                  showCart ? Icons.shopping_cart : Icons.shopping_cart_outlined,
                ),
                tooltip: showCart ? 'Hide Cart' : 'Show Cart',
                onPressed: () => setState(() => showCart = !showCart),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xff6D0457),
                    side: const BorderSide(color: Color(0xff6D0457)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: load,
                  child: const Text('Refresh'),
                ),
              ),
            ],
            const SizedBox(width: 8),
          ],
        ),
      ),
      body: receipt != null
          ? _buildSuccessScreen()
          : isTablet && showCart
              ? Row(
                  children: [
                    Expanded(flex: 7, child: _buildCatalogSection()),
                    Container(width: 1, color: Colors.grey.shade300),
                    Expanded(flex: 5, child: _buildCartSection()),
                  ],
                )
              : Stack(
                  children: [
                    _buildCatalogSection(),
                    if (cart.isNotEmpty && (!isTablet || !showCart))
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 8,
                                offset: const Offset(0, -2),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff6D0457),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              if (isTablet) {
                                setState(() => showCart = true);
                              } else {
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  builder: (context) => FractionallySizedBox(
                                    heightFactor: 0.85,
                                    child:
                                        _buildCartSection(isBottomSheet: true),
                                  ),
                                );
                              }
                            },
                            child: Text(
                              'Checkout · ₹${money(totalPaise)}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }

  Widget _buildCatalogSection() {
    final filteredProducts = products.where((p) {
      final name = (p['name'] as String).toLowerCase();
      return name.contains(searchQuery.toLowerCase());
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'New Sale — Product Catalog',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xff420037),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: TextField(
              onChanged: (val) => setState(() => searchQuery = val),
              decoration: const InputDecoration(
                hintText:
                    'Scan barcode or search product (e.g., Red Rice, Milk)...',
                prefixIcon: Icon(Icons.search, color: Colors.grey),
                suffixIcon: Icon(
                  Icons.qr_code_scanner,
                  color: Color(0xff6D0457),
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                'All',
                'Rice & Grains',
                'Dairy',
                'Oils',
                'Pulses',
                'Spices',
                'Atta',
                'Snacks',
                'Beverages',
              ].map((cat) {
                final isSelected = cat == 'All';
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    selectedColor: const Color(0xff6D0457),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.bold,
                    ),
                    onSelected: (_) {},
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          if (busy) const LinearProgressIndicator(),
          const SizedBox(height: 8),
          Expanded(
            child: GridView.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: MediaQuery.of(context).size.width >= 1200
                    ? 4
                    : (MediaQuery.of(context).size.width >= 800 ? 3 : 2),
                childAspectRatio: 1.25,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: filteredProducts.length,
              itemBuilder: (context, index) {
                final product = filteredProducts[index];
                final id = product['id'] as String;
                final name = product['name'] as String;
                final unit = product['unit'] ?? '';
                final price = product['pricePaise'] as int;
                final icon = product['icon'] ?? '🛍️';
                final qty = cart[id] ?? 0;

                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: qty > 0
                          ? const Color(0xff6D0457)
                          : Colors.grey.shade200,
                      width: qty > 0 ? 1.5 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              width: 65,
                              height: 65,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                icon,
                                style: const TextStyle(fontSize: 34),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    unit.isNotEmpty ? '$name\n$unit' : name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '₹${money(price)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xff6D0457),
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      qty > 0
                          ? Container(
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xffF8EEEE),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xff6D0457),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  InkWell(
                                    onTap: () => change(id, -1),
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
                                    onTap: () => change(id, 1),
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
                                backgroundColor: const Color(0xff6D0457),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                elevation: 0,
                              ),
                              onPressed: () => change(id, 1),
                              child: const Text(
                                'Add',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartSection({bool isBottomSheet = false}) {
    return Container(
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Current Sale (${cart.values.fold(0, (a, b) => a + b)} items)',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Color(0xff420037),
                ),
              ),
              if (cart.isNotEmpty)
                TextButton.icon(
                  onPressed: clearCart,
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: const Text(
                    'Clear',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
            ],
          ),
          const Divider(),
          Expanded(
            child: cart.isEmpty
                ? const Center(
                    child: Text(
                      'Cart is empty',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView(
                    children: cart.entries.map((entry) {
                      final p = products.firstWhere(
                        (item) => item['id'] == entry.key,
                        orElse: () => {
                          'name': 'Item',
                          'pricePaise': 0,
                          'icon': '🛍️',
                        },
                      );
                      final name = p['name'] as String;
                      final unit = p['unit'] ?? '';
                      final price = p['pricePaise'] as int;
                      final icon = p['icon'] ?? '🛍️';
                      final qty = entry.value;
                      final itemTotal = price * qty;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xffFEF8EE),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Text(icon, style: const TextStyle(fontSize: 24)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    unit,
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove, size: 16),
                                  onPressed: () => change(entry.key, -1),
                                ),
                                Text(
                                  '$qty',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add, size: 16),
                                  onPressed: () => change(entry.key, 1),
                                ),
                              ],
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '₹${money(itemTotal)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Subtotal', style: TextStyle(color: Colors.grey)),
              Text(
                '₹${money(subtotalPaise)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('GST (1.8%)', style: TextStyle(color: Colors.grey)),
              Text(
                '₹${money(gstPaise)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text(
                '₹${money(totalPaise)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: Color(0xff6D0457),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff6D0457),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: cart.isEmpty ? null : showPaymentMethodSelector,
            child: Text(
              'Checkout · ₹${money(totalPaise)}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (isBottomSheet) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSuccessScreen() {
    final amt = receipt!['amount'] ?? money(totalPaise);
    final txnId = receipt!['txnId'] ?? 'TXN_LOCAL';
    final payer = receipt!['payerName'] ?? 'Customer';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.check_circle,
                  color: Color(0xff3B8D4C),
                  size: 64,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Sale Completed Successfully!',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Customer: $payer',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Amount Paid'),
                    Text(
                      '₹$amt',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Transaction ID'),
                    Text(
                      txnId,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 32),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff6D0457),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => setState(() => receipt = null),
                  child: const Text('New Sale'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: DatabaseHelper.instance.getOrders(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: const Text('Order History & Sales')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final orders = snapshot.data ?? [];
        return Scaffold(
          appBar: AppBar(title: const Text('Order History & Sales')),
          body: orders.isEmpty
              ? const Center(child: Text('No orders recorded yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final o = orders[index];
                    final orderId = o['orderId']?.toString() ?? 'ord';
                    final amount = o['amount']?.toString() ?? '0.00';
                    final mode = o['paymentMode']?.toString() ?? 'CASH';
                    final payer = o['payerName']?.toString() ?? 'Customer';
                    final status = o['fulfillmentStatus']?.toString() ??
                        o['paymentStatus']?.toString() ??
                        'PAID';

                    String dateStr = '';
                    if (o['createdAt'] is int) {
                      final dt = DateTime.fromMillisecondsSinceEpoch(
                          o['createdAt'] as int);
                      dateStr =
                          '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                    }

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xff6D0457),
                          child: Icon(Icons.receipt, color: Colors.white),
                        ),
                        title: Text('Order #$orderId ($payer)'),
                        subtitle:
                            Text('Mode: $mode · $dateStr · Status: $status'),
                        trailing: Text(
                          '₹$amount',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: Color(0xff6D0457),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
