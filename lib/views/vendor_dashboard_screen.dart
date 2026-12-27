import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import '../market_theme.dart';
import '../database/database_helper.dart';
import '../api/ipypos_api.dart';
import '../res/assets_res.dart';
import 'pos_register_screen.dart';
import 'vendor_orders_screen.dart';
import 'vendor_product_screen.dart';
import 'vendor_payouts_screen.dart';
import 'vendor_store_setup_screen.dart';
import 'welcome_screen.dart';

class VendorDashboardScreen extends StatefulWidget {
  const VendorDashboardScreen({super.key, this.onSignOut});
  final VoidCallback? onSignOut;

  @override
  State<VendorDashboardScreen> createState() => _VendorDashboardScreenState();
}

class _VendorDashboardScreenState extends State<VendorDashboardScreen> {
  int selectedNavIndex =
      0; // 0: Dashboard, 1: Orders, 2: Products, etc., 9: Account, 10: Settings
  String selectedStore = 'Bloom Café • Jamshedpur';
  bool isStoreOpen = true;

  bool isLoading = true;
  num totalSales = 18450;
  int ordersCount = 123;
  int pendingOrdersCount = 3;
  int lowStockCount = 5;
  List<Map<String, dynamic>> incomingOrders = [];
  List<Map<String, dynamic>> lowStockItems = [];

  String userName = 'Aditi Sharma';
  String userEmail = 'aditi@example.com';
  String userImage = '';
  int vendorAccountTabSelectedIndex = 0;
  bool vendorTwoStep = false;

  @override
  void initState() {
    super.initState();
    loadVendorData();
    loadUserProfile();
  }

  Future<void> loadUserProfile() async {
    try {
      final me = await AuthService().getMe();
      if (me is Map && mounted) {
        setState(() {
          userName = me['name'] ?? me['fullName'] ?? userName;
          userEmail = me['email'] ?? userEmail;
          userImage = me['imageUrl'] ?? me['image'] ?? userImage;
        });
      }
    } catch (_) {}

    try {
      final dash = await VendorService().getDashboard();
      if (dash is Map && mounted) {
        setState(() {
          if (dash['storeName'] != null) selectedStore = dash['storeName'];
        });
      }
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      userName = prefs.getString('vendor.store.name') ??
          prefs.getString('baishakheemarket.user.name') ??
          userName;
      userEmail = prefs.getString('baishakheemarket.user.email') ?? userEmail;
      userImage = prefs.getString('baishakheemarket.user.image') ?? userImage;
    });
  }

  Future<void> loadVendorData() async {
    setState(() => isLoading = true);
    try {
      final ords = await DatabaseHelper.instance.getOrders();
      final cat = await DatabaseHelper.instance.getCatalog();

      num salesSum = 0;
      for (final o in ords) {
        salesSum += (o['amount'] as num? ?? 0);
      }

      final lowStock = cat.where((p) {
        final stock = p['stock'];
        if (stock is int) return stock <= 5;
        return false;
      }).toList();

      if (!mounted) return;
      setState(() {
        totalSales = salesSum > 0 ? salesSum : 18450;
        ordersCount = ords.isNotEmpty ? ords.length : 123;
        pendingOrdersCount = ords
            .where((o) =>
                (o['fulfillmentStatus'] ?? o['paymentStatus']) != 'DELIVERED')
            .length;
        if (pendingOrdersCount == 0) pendingOrdersCount = 3;
        lowStockCount = lowStock.isNotEmpty ? lowStock.length : 5;
        incomingOrders = ords.isNotEmpty ? ords.take(5).toList() : [];
        lowStockItems = lowStock.isNotEmpty
            ? lowStock
            : [
                {'name': 'Coffee beans', 'stock': '2 kg'},
                {'name': 'Whole milk', 'stock': '4 L'},
                {'name': 'Paper cups', 'stock': '18 pcs'},
              ];
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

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

  void showProfileDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vendor Account Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: const Color(0xff6D0457),
              backgroundImage: userImage.isNotEmpty
                  ? NetworkImage(resolveImageUrl(userImage))
                  : null,
              child: userImage.isEmpty
                  ? Text(
                      userName.isNotEmpty
                          ? userName
                              .split(' ')
                              .map((e) => e.isNotEmpty ? e[0] : '')
                              .take(2)
                              .join()
                              .toUpperCase()
                          : 'AS',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold),
                    )
                  : null,
            ),
            const SizedBox(height: 16),
            Text(userName,
                style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: Color(0xff2D150F))),
            const SizedBox(height: 4),
            Text(userEmail,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
            const SizedBox(height: 16),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.person, color: Color(0xff6D0457)),
              title: const Text('Vendor Account'),
              onTap: () {
                Navigator.pop(context);
                setState(() => selectedNavIndex = 9);
              },
            ),
            ListTile(
              leading: const Icon(Icons.store, color: Color(0xff6D0457)),
              title: const Text('Store Setup & KYC'),
              onTap: () {
                Navigator.pop(context);
                setState(() => selectedNavIndex = 10);
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title:
                  const Text('Sign out', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                if (widget.onSignOut != null) {
                  widget.onSignOut!();
                } else {
                  Get.offAll(() => const WelcomeScreen());
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void showEditProfileDialog() {
    final nameCtrl = TextEditingController(text: userName);
    final emailCtrl = TextEditingController(text: userEmail);
    final imageCtrl = TextEditingController(text: userImage);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Vendor Profile'),
        content: SizedBox(
          width: 450,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Full Name', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Email', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                        child: TextField(
                            controller: imageCtrl,
                            decoration: const InputDecoration(
                                labelText: 'Profile Image URL',
                                border: OutlineInputBorder()))),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff6D0457),
                          foregroundColor: Colors.white),
                      onPressed: () async {
                        final picker = ImagePicker();
                        final img = await picker.pickImage(
                            source: ImageSource.gallery, imageQuality: 80);
                        if (img != null) {
                          setState(() => imageCtrl.text = img.path);
                          Get.snackbar(
                              'Image Selected', 'Profile image attached.');
                        }
                      },
                      icon: const Icon(Icons.photo_library, size: 16),
                      label: const Text('Pick'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xff6D0457)),
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString(
                  'baishakheemarket.user.name', nameCtrl.text.trim());
              await prefs.setString(
                  'baishakheemarket.user.email', emailCtrl.text.trim());
              await prefs.setString(
                  'baishakheemarket.user.image', imageCtrl.text.trim());

              Navigator.pop(context);
              await loadUserProfile();
              Get.snackbar('Success', 'Profile updated successfully!',
                  backgroundColor: Colors.green, colorText: Colors.white);
            },
            child: const Text('Save Profile'),
          ),
        ],
      ),
    );
  }

  void showChangePasswordDialog() {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Password'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: oldCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'Current Password',
                    border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'New Password', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'Confirm New Password',
                    border: OutlineInputBorder()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xff6D0457)),
            onPressed: () async {
              if (newCtrl.text.isEmpty || newCtrl.text != confirmCtrl.text) {
                Get.snackbar(
                    'Error', 'New passwords do not match or are empty.');
                return;
              }
              try {
                await AuthService().changePassword(oldCtrl.text, newCtrl.text);
                Navigator.pop(context);
                Get.snackbar('Success', 'Password changed successfully!',
                    backgroundColor: Colors.green, colorText: Colors.white);
              } catch (e) {
                Get.snackbar('Error', e.toString());
              }
            },
            child: const Text('Update Password'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      backgroundColor: const Color(0xffFEF8EE),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Sidebar (Desktop)
          if (wide)
            Container(
              width: 260,
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      children: [
                        Image.asset(
                          AssetsRes.BAISHAKHEEMARKET_PLUM_BAG_LOGO,
                          height: 36,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: marketAccent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.shopping_bag,
                                color: Colors.white, size: 20),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Color(0xffE5D8CC)),
                  const SizedBox(height: 12),
                  _sidebarItem(Icons.dashboard_outlined, 'Dashboard', 0),
                  _sidebarItem(Icons.shopping_bag_outlined, 'Orders', 1,
                      badge: '$pendingOrdersCount'),
                  _sidebarItem(Icons.inventory_2_outlined, 'Products', 2),
                  _sidebarItem(Icons.category_outlined, 'Inventory', 3),
                  _sidebarItem(
                      Icons.point_of_sale_outlined, 'Point of sale', 4),
                  _sidebarItem(Icons.people_outline, 'Customers', 5),
                  _sidebarItem(Icons.local_offer_outlined, 'Offers', 6),
                  _sidebarItem(
                      Icons.account_balance_wallet_outlined, 'Payouts', 7),
                  _sidebarItem(Icons.bar_chart_outlined, 'Reports', 8),
                  _sidebarItem(Icons.person_outline, 'Account', 9),
                  _sidebarItem(Icons.settings_outlined, 'Settings', 10),
                  const Spacer(),
                  const Divider(height: 1, color: Color(0xffE5D8CC)),
                  _sidebarItem(Icons.help_outline, 'Help & support', 11),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          // Main Content Area
          Expanded(
            child: Column(
              children: [
                // Top Header Bar
                Container(
                  height: 76,
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border:
                        Border(bottom: BorderSide(color: Color(0xffE5D8CC))),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: marketCardEdge),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.storefront_outlined,
                                size: 18, color: Color(0xff6D0457)),
                            const SizedBox(width: 8),
                            Text(
                              selectedStore,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xff2D150F)),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.keyboard_arrow_down,
                                size: 18, color: Colors.grey),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      Container(
                        height: 24,
                        width: 1,
                        color: Colors.grey.shade300,
                      ),
                      const SizedBox(width: 24),
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: isStoreOpen ? Colors.green : Colors.grey,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isStoreOpen ? 'Store open' : 'Store closed',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Color(0xff2D150F)),
                          ),
                        ],
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.notifications_none),
                        onPressed: () => Get.snackbar(
                            'Notifications', 'No new vendor alerts.'),
                      ),
                      const SizedBox(width: 16),
                      InkWell(
                        onTap: showProfileDialog,
                        borderRadius: BorderRadius.circular(20),
                        child: CircleAvatar(
                          radius: 20,
                          backgroundColor: const Color(0xff6D0457),
                          backgroundImage: userImage.isNotEmpty
                              ? NetworkImage(resolveImageUrl(userImage))
                              : null,
                          child: userImage.isEmpty
                              ? Text(
                                  userName.isNotEmpty
                                      ? userName
                                          .split(' ')
                                          .map((e) => e.isNotEmpty ? e[0] : '')
                                          .take(2)
                                          .join()
                                          .toUpperCase()
                                      : 'AS',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14),
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
                // Body View Content
                Expanded(
                  child: selectedNavIndex == 1
                      ? const VendorOrdersScreen()
                      : selectedNavIndex == 2
                          ? const VendorProductScreen()
                          : selectedNavIndex == 7
                              ? const VendorPayoutsScreen()
                              : selectedNavIndex == 9
                                  ? _buildVendorAccountTab()
                                  : selectedNavIndex == 10
                                      ? const VendorStoreSetupScreen()
                                      : _buildDashboardContent(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebarItem(IconData icon, String title, int index, {String? badge}) {
    final isSelected = selectedNavIndex == index;
    return InkWell(
      onTap: () => setState(() => selectedNavIndex = index),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
            if (badge != null) ...[
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xff6D0457),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildVendorAccountTab() {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Vendor account',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Color(0xff2D150F),
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xff6D0457),
                  side: const BorderSide(color: Color(0xff6D0457)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
                onPressed: showEditProfileDialog,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit profile',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _vendorAccountTabItem('Overview', 0),
              _vendorAccountTabItem('Business documents', 1),
              _vendorAccountTabItem('Bank details', 2),
              _vendorAccountTabItem('Security', 3),
            ],
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xffE5D8CC)),
          const SizedBox(height: 24),
          // Top Profile Card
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
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: const Color(0xffF8EEEE),
                  backgroundImage: userImage.isNotEmpty
                      ? NetworkImage(resolveImageUrl(userImage))
                      : null,
                  child: userImage.isEmpty
                      ? Text(
                          initials,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                            color: Color(0xff6D0457),
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          color: Color(0xff2D150F),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Store owner',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(height: 40, width: 1, color: Colors.grey.shade300),
                const SizedBox(width: 24),
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.mail_outline,
                              size: 16, color: Colors.grey.shade600),
                          const SizedBox(width: 8),
                          Text(userEmail,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xff2D150F))),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.phone_iphone_outlined,
                              size: 16, color: Colors.grey.shade600),
                          const SizedBox(width: 8),
                          const Text('+91 ••••• •••321',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xff2D150F))),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(height: 40, width: 1, color: Colors.grey.shade300),
                const SizedBox(width: 24),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xffE6F4EA),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_outline,
                          size: 16, color: Color(0xff137333)),
                      SizedBox(width: 6),
                      Text(
                        'Verified',
                        style: TextStyle(
                          color: Color(0xff137333),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Middle Row: Store Details & Business Verification / Payout Account
          Row(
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.storefront_outlined,
                                  color: Color(0xff6D0457), size: 22),
                              SizedBox(width: 10),
                              Text(
                                'Store details',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18,
                                  color: Color(0xff2D150F),
                                ),
                              ),
                            ],
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xff6D0457),
                              side: const BorderSide(color: Color(0xff6D0457)),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                            ),
                            onPressed: () =>
                                setState(() => selectedNavIndex = 10),
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Edit',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          height: 180,
                          width: double.infinity,
                          child: Image.network(
                            'https://images.unsplash.com/photo-1554118811-1e0d58224f24',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: const Color(0xffF8EEEE),
                              child: const Center(
                                  child: Text('☕',
                                      style: TextStyle(fontSize: 50))),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Bloom Café',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 22,
                          color: Color(0xff2D150F),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined,
                              size: 18, color: Colors.grey.shade600),
                          const SizedBox(width: 8),
                          Text('24 Park Road, Jamshedpur',
                              style: TextStyle(
                                  color: Colors.grey.shade700,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500)),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xffF8EEEE),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text('Store ID: BM-1048',
                                style: TextStyle(
                                    color: Color(0xff6D0457),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.access_time_outlined,
                              size: 18, color: Colors.grey.shade600),
                          const SizedBox(width: 8),
                          Text('8:00 AM – 9:00 PM',
                              style: TextStyle(
                                  color: Colors.grey.shade700,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 5,
                child: Column(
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
                              const Row(
                                children: [
                                  Icon(Icons.verified_outlined,
                                      color: Color(0xff6D0457), size: 22),
                                  SizedBox(width: 10),
                                  Text(
                                    'Business verification',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 18,
                                      color: Color(0xff2D150F),
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xffE6F4EA),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.check_circle_outline,
                                        size: 14, color: Color(0xff137333)),
                                    SizedBox(width: 4),
                                    Text('Verified',
                                        style: TextStyle(
                                            color: Color(0xff137333),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Divider(height: 1),
                          const SizedBox(height: 16),
                          _verificationRow('Identity verified'),
                          const SizedBox(height: 12),
                          _verificationRow('Business documents verified'),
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
                          const Row(
                            children: [
                              Icon(Icons.account_balance_outlined,
                                  color: Color(0xff6D0457), size: 22),
                              SizedBox(width: 10),
                              Text(
                                'Payout account',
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
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Center(
                                    child: Text('🏦',
                                        style: TextStyle(fontSize: 18))),
                              ),
                              const SizedBox(width: 12),
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('HDFC Bank •••• 4821',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: Color(0xff2D150F))),
                                ],
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text('Default',
                                    style: TextStyle(
                                        color: Colors.green,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          InkWell(
                            onTap: () => setState(() => selectedNavIndex = 7),
                            child: const Row(
                              children: [
                                Text(
                                  'Manage bank details',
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
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Bottom Security Bar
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
                const Icon(Icons.lock_outline,
                    color: Color(0xff6D0457), size: 22),
                const SizedBox(width: 10),
                const Text(
                  'Account security',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: Color(0xff2D150F),
                  ),
                ),
                const Spacer(),
                const Text('Two-step verification',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(vendorTwoStep ? 'On' : 'Off',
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    elevation: 0,
                  ),
                  onPressed: () =>
                      setState(() => vendorTwoStep = !vendorTwoStep),
                  child: Text(vendorTwoStep ? 'Disable' : 'Enable',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 24),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xff6D0457),
                    side: const BorderSide(color: Color(0xff6D0457)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                  ),
                  onPressed: showChangePasswordDialog,
                  child: const Text('Change password',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 16),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                  ),
                  onPressed: () {
                    if (widget.onSignOut != null) {
                      widget.onSignOut!();
                    } else {
                      Get.offAll(() => const WelcomeScreen());
                    }
                  },
                  icon: const Icon(Icons.logout, size: 16),
                  label: const Text('Sign out',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _vendorAccountTabItem(String title, int index) {
    final isSelected = vendorAccountTabSelectedIndex == index;
    return InkWell(
      onTap: () => setState(() => vendorAccountTabSelectedIndex = index),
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

  Widget _verificationRow(String text) {
    return Row(
      children: [
        const Icon(Icons.check_circle, color: Color(0xff137333), size: 18),
        const SizedBox(width: 10),
        Text(text,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xff2D150F))),
      ],
    );
  }

  Widget _buildDashboardContent() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dashboard',
                    style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Color(0xff2D150F)),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '📅 Today, 16 Dec 2026',
                    style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                        fontSize: 14),
                  ),
                ],
              ),
              Row(
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xff6D0457),
                      side: const BorderSide(color: Color(0xff6D0457)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 12),
                    ),
                    onPressed: () => setState(() => selectedNavIndex = 2),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add product',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff6D0457),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      elevation: 0,
                    ),
                    onPressed: () => Get.to(() => PosRegisterScreen()),
                    icon: const Icon(Icons.point_of_sale, size: 18),
                    label: const Text('Open POS',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 28),
          // 4 Stat Cards
          Row(
            children: [
              Expanded(
                  child: _statCard(
                      'Total sales',
                      '₹${totalSales.toStringAsFixed(0)}',
                      Icons.trending_up,
                      Colors.purple)),
              const SizedBox(width: 20),
              Expanded(
                  child: _statCard('Orders', '$ordersCount',
                      Icons.shopping_cart_outlined, Colors.amber.shade800)),
              const SizedBox(width: 20),
              Expanded(
                  child: _statCard('Pending orders', '$pendingOrdersCount',
                      Icons.assignment_outlined, Colors.blue)),
              const SizedBox(width: 20),
              Expanded(
                  child: _statCard('Low stock', '$lowStockCount',
                      Icons.inventory_2_outlined, Colors.deepOrange)),
            ],
          ),
          const SizedBox(height: 28),
          // Middle Row: Sales Overview & Low Stock
          Row(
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
                          offset: const Offset(0, 3)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Sales overview',
                            style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                                color: Color(0xff2D150F)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: marketCardEdge),
                            ),
                            child: const Row(
                              children: [
                                Text('Last 7 days',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13)),
                                SizedBox(width: 6),
                                Icon(Icons.keyboard_arrow_down,
                                    size: 16, color: Colors.grey),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 220,
                        child: Stack(
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                '₹25,000',
                                '₹20,000',
                                '₹15,000',
                                '₹10,000',
                                '₹5,000',
                                '₹0'
                              ]
                                  .map((label) => Row(
                                        children: [
                                          Text(label,
                                              style: TextStyle(
                                                  color: Colors.grey.shade500,
                                                  fontSize: 11)),
                                          const SizedBox(width: 8),
                                          Expanded(
                                              child: Divider(
                                                  color: Colors.grey.shade200,
                                                  height: 1)),
                                        ],
                                      ))
                                  .toList(),
                            ),
                            Positioned(
                              bottom: 0,
                              left: 40,
                              right: 0,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  '10 Dec',
                                  '11 Dec',
                                  '12 Dec',
                                  '13 Dec',
                                  '14 Dec',
                                  '15 Dec',
                                  '16 Dec'
                                ]
                                    .map((d) => Text(d,
                                        style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold)))
                                    .toList(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 4,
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
                          offset: const Offset(0, 3)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Low stock',
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            color: Color(0xff2D150F)),
                      ),
                      const SizedBox(height: 16),
                      if (lowStockItems.isEmpty)
                        const Text('All items are well-stocked.',
                            style: TextStyle(color: Colors.grey))
                      else
                        ...lowStockItems.map((item) => Column(
                              children: [
                                _lowStockItem(
                                  item['name']?.toString() ?? 'Item',
                                  '${item['stock'] ?? 5} left',
                                ),
                                const Divider(height: 16),
                              ],
                            )),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () => setState(() => selectedNavIndex = 3),
                        child: const Text(
                          'Manage inventory →',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xff6D0457),
                              fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          // Bottom Table: Incoming Orders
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
                    offset: const Offset(0, 3)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Incoming orders',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          color: Color(0xff2D150F)),
                    ),
                    InkWell(
                      onTap: () => setState(() => selectedNavIndex = 1),
                      child: const Text(
                        'View all →',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xff6D0457),
                            fontSize: 14),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                incomingOrders.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                            child: Text('No incoming orders found.',
                                style: TextStyle(color: Colors.grey))),
                      )
                    : Table(
                        columnWidths: const {
                          0: FlexColumnWidth(1.2),
                          1: FlexColumnWidth(2),
                          2: FlexColumnWidth(1.2),
                          3: FlexColumnWidth(1.2),
                          4: FlexColumnWidth(1.2),
                          5: FlexColumnWidth(1.5),
                        },
                        defaultVerticalAlignment:
                            TableCellVerticalAlignment.middle,
                        children: [
                          TableRow(
                            decoration:
                                BoxDecoration(color: Colors.grey.shade50),
                            children: const [
                              Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text('Order',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey))),
                              Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text('Items',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey))),
                              Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text('Type',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey))),
                              Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text('Total',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey))),
                              Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text('Status',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey))),
                              Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text('Action',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey))),
                            ],
                          ),
                          ...incomingOrders.map((o) {
                            final orderId = o['orderId']?.toString() ?? '1048';
                            final shortId =
                                '#${orderId.substring(0, min(6, orderId.length))}';
                            final amt = o['amount'] as num? ?? 240;
                            final mode = o['paymentMode']?.toString() ??
                                'CASH_ON_DELIVERY';
                            final type = mode.contains('DELIVERY')
                                ? 'Delivery'
                                : 'Pickup';
                            final status =
                                o['fulfillmentStatus']?.toString() ?? 'New';

                            Color statusColor = Colors.green;
                            if (status == 'Preparing') {
                              statusColor = Colors.orange;
                            }
                            if (status == 'Ready') {
                              statusColor = Colors.green.shade700;
                            }

                            return _orderRow(
                                shortId,
                                '2 × Items',
                                type,
                                '₹${amt.toStringAsFixed(0)}',
                                status,
                                statusColor,
                                status == 'New'
                                    ? 'Accept'
                                    : (status == 'Ready'
                                        ? 'Complete'
                                        : 'Mark ready'));
                          }),
                        ],
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: marketCardEdge),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                      fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                      color: Color(0xff2D150F))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _lowStockItem(String name, String qty) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(name,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Color(0xff2D150F))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xffFEF3E2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(qty,
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Color(0xffB45309))),
        ),
      ],
    );
  }

  TableRow _orderRow(String id, String items, String type, String total,
      String status, Color statusColor, String actionText) {
    return TableRow(
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xffE5D8CC)))),
      children: [
        Padding(
          padding: const EdgeInsets.all(14),
          child: Text(id,
              style: const TextStyle(
                  fontWeight: FontWeight.w900, color: Color(0xff6D0457))),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Text(items,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Color(0xff2D150F))),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                  type == 'Pickup'
                      ? Icons.storefront_outlined
                      : Icons.delivery_dining_outlined,
                  size: 16,
                  color: Colors.grey),
              const SizedBox(width: 6),
              Text(type,
                  style: TextStyle(
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Text(total,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Color(0xff2D150F))),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              status,
              style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: actionText == 'Accept'
              ? ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff6D0457),
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  onPressed: () => Get.snackbar(
                      'Order Accepted', 'Order $id accepted successfully.'),
                  child: const Text('Accept',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                )
              : actionText == 'Mark ready'
                  ? OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xff6D0457),
                        side: const BorderSide(color: Color(0xff6D0457)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => Get.snackbar(
                          'Order Ready', 'Order $id marked as ready.'),
                      child: const Text('Mark ready',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13)),
                    )
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff6D0457),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      onPressed: () => Get.snackbar('Order Completed',
                          'Order $id completed successfully.'),
                      child: const Text('Complete',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
        ),
      ],
    );
  }
}
