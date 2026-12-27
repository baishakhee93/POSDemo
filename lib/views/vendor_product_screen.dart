import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../database/database_helper.dart';
import '../api/ipypos_api.dart';
import '../market_theme.dart';

class VendorProductScreen extends StatefulWidget {
  const VendorProductScreen({super.key});

  @override
  State<VendorProductScreen> createState() => _VendorProductScreenState();
}

class _VendorProductScreenState extends State<VendorProductScreen> {
  bool isAddingProduct = false;
  int addModeIndex = 0; // 0: Manual entry, 1: Import JSON
  int productTabSelectedIndex = 0; // 0: All, 1: Active, 2: Drafts
  String searchQuery = '';
  String selectedCategoryFilter = 'All categories';
  String selectedStockFilter = 'Stock status';
  List<Map<String, dynamic>> products = [];
  bool isLoading = true;

  final List<Map<String, TextEditingController>> manualRows = [
    {
      'name': TextEditingController(text: 'Mineral Water 1L'),
      'sku': TextEditingController(text: 'VND-BEV-001'),
      'category': TextEditingController(text: 'Beverages'),
      'price': TextEditingController(text: '20'),
      'stock': TextEditingController(text: '100'),
      'imageUrl': TextEditingController(
          text: 'https://images.unsplash.com/photo-1523362628745-0c100150b504'),
    },
    {
      'name': TextEditingController(text: 'Espresso'),
      'sku': TextEditingController(text: 'ES-101'),
      'category': TextEditingController(text: 'Hot coffee'),
      'price': TextEditingController(text: '90'),
      'stock': TextEditingController(text: '30'),
      'imageUrl': TextEditingController(
          text: 'https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd'),
    },
    {
      'name': TextEditingController(text: 'Cold brew'),
      'sku': TextEditingController(text: 'CB-102'),
      'category': TextEditingController(text: 'Cold coffee'),
      'price': TextEditingController(text: '160'),
      'stock': TextEditingController(text: '20'),
      'imageUrl': TextEditingController(
          text: 'https://images.unsplash.com/photo-1517701604599-bb29b565090c'),
    },
  ];

  final jsonInputController = TextEditingController(
    text:
        '[\n  {\n    "name": "Mineral Water 1L",\n    "sku": "VND-BEV-001",\n    "category": "Beverages",\n    "price": 20.0,\n    "stock": 100,\n    "imageUrl": "https://images.unsplash.com/photo-1523362628745-0c100150b504"\n  },\n  {\n    "name": "Espresso",\n    "sku": "ES-101",\n    "category": "Hot coffee",\n    "price": 90.0,\n    "stock": 30,\n    "imageUrl": "https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd"\n  }\n]',
  );

  @override
  void initState() {
    super.initState();
    loadProducts();
  }

  @override
  void dispose() {
    for (final row in manualRows) {
      row['name']?.dispose();
      row['sku']?.dispose();
      row['category']?.dispose();
      row['price']?.dispose();
      row['stock']?.dispose();
      row['imageUrl']?.dispose();
    }
    jsonInputController.dispose();
    super.dispose();
  }

  Future<void> loadProducts() async {
    setState(() => isLoading = true);
    List<Map<String, dynamic>> list = [];
    try {
      final res = await ProductService().allProducts();
      if (res is List) {
        list = res.map((e) => Map<String, dynamic>.from(e)).toList();
      } else if (res is Map && res['content'] is List) {
        list = (res['content'] as List)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {}

    if (list.isEmpty) {
      list = await DatabaseHelper.instance.getCatalog();
    }

    if (!mounted) return;
    setState(() {
      products = list;
      isLoading = false;
    });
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

  List<String> get availableCategories {
    final set = <String>{'All categories'};
    for (final p in products) {
      final cat = p['category']?.toString().trim();
      if (cat != null && cat.isNotEmpty) set.add(cat);
    }
    return set.toList();
  }

  Future<void> deleteProduct(String id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Are you sure you want to delete "$name"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await DatabaseHelper.instance.deleteProduct(id);
      await loadProducts();
      Get.snackbar('Deleted', 'Product "$name" deleted successfully.');
    }
  }

  void showEditProductDialog(Map<String, dynamic>? productToEdit) {
    final nameCtrl =
        TextEditingController(text: productToEdit?['name']?.toString() ?? '');
    final skuCtrl = TextEditingController(
        text: productToEdit?['unit'] ?? productToEdit?['sku'] ?? 'SKU-001');
    final categoryCtrl = TextEditingController(
        text: productToEdit?['category']?.toString() ?? 'General');
    final priceCtrl = TextEditingController(
        text:
            ((productToEdit?['pricePaise'] ?? 10000) / 100).toStringAsFixed(0));
    final stockCtrl = TextEditingController(
        text: productToEdit?['stock']?.toString() ?? '10');
    final imageCtrl = TextEditingController(
        text: productToEdit?['imageUrl']?.toString() ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
            productToEdit == null ? 'Add New Product' : 'Edit Product Details'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Product Name',
                        border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(
                    controller: skuCtrl,
                    decoration: const InputDecoration(
                        labelText: 'SKU / Unit', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(
                    controller: categoryCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Category', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                        child: TextField(
                            controller: priceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Price (₹)',
                                border: OutlineInputBorder()))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: TextField(
                            controller: stockCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Stock',
                                border: OutlineInputBorder()))),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                        child: TextField(
                            controller: imageCtrl,
                            decoration: const InputDecoration(
                                labelText: 'Image URL (Unsplash / HTTPS)',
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
                              'Image Selected', 'Local image attached.');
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
              final priceVal = double.tryParse(priceCtrl.text) ?? 100.0;
              final stockVal = int.tryParse(stockCtrl.text) ?? 10;
              final id = productToEdit?['id'] ??
                  'p_${DateTime.now().millisecondsSinceEpoch}';
              await DatabaseHelper.instance.saveProduct({
                ...productToEdit ?? {},
                'id': id,
                'name': nameCtrl.text.trim(),
                'unit': skuCtrl.text.trim(),
                'category': categoryCtrl.text.trim(),
                'pricePaise': (priceVal * 100).round(),
                'stock': stockVal,
                'imageUrl': imageCtrl.text.trim(),
                'icon': '☕',
              });
              Navigator.pop(context);
              await loadProducts();
              Get.snackbar('Success', 'Product saved successfully!');
            },
            child: const Text('Save Product'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isAddingProduct) {
      return _buildAddProductsView();
    }
    return _buildProductsListView();
  }

  Widget _buildProductsListView() {
    final filtered = products.where((p) {
      final name = p['name']?.toString().toLowerCase() ?? '';
      final sku = p['unit']?.toString().toLowerCase() ?? '';
      final category = p['category']?.toString().toLowerCase() ?? '';

      final matchesSearch = name.contains(searchQuery.toLowerCase()) ||
          sku.contains(searchQuery.toLowerCase());
      final matchesCategory = selectedCategoryFilter == 'All categories' ||
          category == selectedCategoryFilter.toLowerCase();

      final stock = p['stock'] is int ? p['stock'] as int : 10;
      final matchesStock = selectedStockFilter == 'Stock status' ||
          (selectedStockFilter == 'In stock' && stock > 0) ||
          (selectedStockFilter == 'Out of stock' && stock <= 0);

      final matchesTab = switch (productTabSelectedIndex) {
        0 => true,
        1 => stock > 0,
        2 => stock <= 0,
        _ => true,
      };

      return matchesSearch && matchesCategory && matchesStock && matchesTab;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Products',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Color(0xff2D150F),
                ),
              ),
              Row(
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xff6D0457),
                      side: const BorderSide(color: Color(0xff6D0457)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 12),
                    ),
                    onPressed: () => Get.snackbar(
                        'Import CSV', 'CSV import wizard initiated.'),
                    icon: const Icon(Icons.upload_file, size: 18),
                    label: const Text('Import CSV',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff6D0457),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      elevation: 0,
                    ),
                    onPressed: () => setState(() => isAddingProduct = true),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add product',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _productTabItem('All products (${products.length})', 0),
              _productTabItem(
                  'Active (${products.where((p) => (p['stock'] ?? 10) > 0).length})',
                  1),
              _productTabItem(
                  'Drafts (${products.where((p) => (p['stock'] ?? 0) <= 0).length})',
                  2),
            ],
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xffE5D8CC)),
          const SizedBox(height: 24),
          // Search & Filter bar
          Row(
            children: [
              Expanded(
                flex: 4,
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: marketCardEdge),
                  ),
                  child: TextField(
                    onChanged: (val) => setState(() => searchQuery = val),
                    decoration: const InputDecoration(
                      hintText: 'Search by name or SKU',
                      prefixIcon:
                          Icon(Icons.search, color: Colors.grey, size: 20),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              PopupMenuButton<String>(
                onSelected: (val) =>
                    setState(() => selectedCategoryFilter = val),
                itemBuilder: (context) => availableCategories
                    .map((c) => PopupMenuItem(value: c, child: Text(c)))
                    .toList(),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: marketCardEdge),
                  ),
                  child: Row(
                    children: [
                      Text(selectedCategoryFilter,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(width: 8),
                      const Icon(Icons.keyboard_arrow_down,
                          size: 18, color: Colors.grey),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              PopupMenuButton<String>(
                onSelected: (val) => setState(() => selectedStockFilter = val),
                itemBuilder: (context) => [
                  'Stock status',
                  'In stock',
                  'Out of stock'
                ].map((s) => PopupMenuItem(value: s, child: Text(s))).toList(),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: marketCardEdge),
                  ),
                  child: Row(
                    children: [
                      Text(selectedStockFilter,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(width: 8),
                      const Icon(Icons.keyboard_arrow_down,
                          size: 18, color: Colors.grey),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.black87,
                  side: BorderSide(color: marketCardEdge),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                ),
                onPressed: () => loadProducts(),
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Refresh',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Products Table
          Container(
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
                Table(
                  columnWidths: const {
                    0: FlexColumnWidth(0.6),
                    1: FlexColumnWidth(3.5),
                    2: FlexColumnWidth(2),
                    3: FlexColumnWidth(1.5),
                    4: FlexColumnWidth(1.5),
                    5: FlexColumnWidth(1.5),
                    6: FlexColumnWidth(1.5),
                  },
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: [
                    TableRow(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20)),
                      ),
                      children: const [
                        Padding(
                            padding: EdgeInsets.all(14),
                            child: Checkbox(value: false, onChanged: null)),
                        Padding(
                            padding: EdgeInsets.all(14),
                            child: Text('Product',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey))),
                        Padding(
                            padding: EdgeInsets.all(14),
                            child: Text('Category',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey))),
                        Padding(
                            padding: EdgeInsets.all(14),
                            child: Text('Price',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey))),
                        Padding(
                            padding: EdgeInsets.all(14),
                            child: Text('Stock',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey))),
                        Padding(
                            padding: EdgeInsets.all(14),
                            child: Text('Status',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey))),
                        Padding(
                            padding: EdgeInsets.all(14),
                            child: Text('Actions',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey))),
                      ],
                    ),
                    ...filtered.map((p) {
                      final id = p['id']?.toString() ?? '';
                      final name = p['name']?.toString() ?? 'Product';
                      final sku = p['unit']?.toString() ?? 'SKU-001';
                      final category = p['category']?.toString() ?? 'General';
                      final pricePaise = p['pricePaise'] is int
                          ? p['pricePaise'] as int
                          : 12000;
                      final priceStr = '₹${money(pricePaise)}';
                      final stock = p['stock']?.toString() ?? '20';
                      final imageUrl = p['imageUrl']?.toString() ??
                          p['imageUrls']?.toString() ??
                          '';
                      final icon = p['icon']?.toString() ?? '☕';
                      final stockInt = int.tryParse(stock) ?? 20;

                      Color badgeColor = Colors.green.shade100;
                      Color badgeText = Colors.green.shade900;
                      String stockLabel = stock;
                      if (stockInt <= 0) {
                        badgeColor = Colors.red.shade100;
                        badgeText = Colors.red.shade900;
                        stockLabel = 'Out of stock';
                      } else if (stockInt <= 5) {
                        badgeColor = Colors.amber.shade100;
                        badgeText = Colors.amber.shade900;
                        stockLabel = '$stock left';
                      }

                      return _productTableRow(
                        name,
                        sku,
                        category,
                        priceStr,
                        stockLabel,
                        'Active',
                        Colors.green,
                        imageUrl: imageUrl,
                        fallbackIcon: icon,
                        stockBadgeColor: stockInt <= 5 ? badgeColor : null,
                        stockTextColor: stockInt <= 5 ? badgeText : null,
                        onEdit: () => showEditProductDialog(p),
                        onDelete: () => deleteProduct(id, name),
                      );
                    }),
                    if (filtered.isEmpty)
                      _productTableRow(
                        'Americano',
                        'SKU: AM-001',
                        'Hot coffee',
                        '₹120',
                        '48',
                        'Active',
                        Colors.green,
                        fallbackIcon: '☕',
                        onEdit: () {},
                        onDelete: () {},
                      ),
                  ],
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Showing 1–${filtered.length} of ${products.length}',
                        style: TextStyle(
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500),
                      ),
                      Row(
                        children: [
                          IconButton(
                              icon: const Icon(Icons.chevron_left),
                              onPressed: () {}),
                          ...List.generate(
                              4,
                              (i) => Container(
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 4),
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: i == 0
                                          ? const Color(0xff6D0457)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text('${i + 1}',
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: i == 0
                                                ? Colors.white
                                                : Colors.black87)),
                                  )),
                          IconButton(
                              icon: const Icon(Icons.chevron_right),
                              onPressed: () {}),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddProductsView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => isAddingProduct = false),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_back, color: Color(0xff6D0457), size: 18),
                SizedBox(width: 8),
                Text(
                  'Back to products',
                  style: TextStyle(
                    color: Color(0xff6D0457),
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Add products',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: Color(0xff2D150F),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _addModeTab('Manual entry', 0),
              const SizedBox(width: 24),
              _addModeTab('Import JSON', 1),
            ],
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xffE5D8CC)),
          const SizedBox(height: 24),
          if (addModeIndex == 0)
            _buildManualEntryForm()
          else
            _buildImportJsonView(),
        ],
      ),
    );
  }

  Widget _buildManualEntryForm() {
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
              const Text(
                'Product details',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  color: Color(0xff2D150F),
                ),
              ),
              const SizedBox(height: 20),
              Table(
                columnWidths: const {
                  0: FlexColumnWidth(1.2),
                  1: FlexColumnWidth(2.5),
                  2: FlexColumnWidth(1.5),
                  3: FlexColumnWidth(2),
                  4: FlexColumnWidth(1.2),
                  5: FlexColumnWidth(1.2),
                  6: FlexColumnWidth(1),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  TableRow(
                    decoration: BoxDecoration(color: Colors.grey.shade50),
                    children: const [
                      Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Image',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey))),
                      Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Product name',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey))),
                      Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('SKU',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey))),
                      Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Category',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey))),
                      Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Price (₹)',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey))),
                      Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Stock',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey))),
                      Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Actions',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey))),
                    ],
                  ),
                  ...manualRows.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final row = entry.value;
                    return _manualRow(row, idx);
                  }),
                ],
              ),
              const SizedBox(height: 20),
              InkWell(
                onTap: () {
                  setState(() {
                    manualRows.add({
                      'name': TextEditingController(text: 'New Product'),
                      'sku': TextEditingController(
                          text: 'SKU-${100 + manualRows.length}'),
                      'category': TextEditingController(text: 'General'),
                      'price': TextEditingController(text: '100'),
                      'stock': TextEditingController(text: '15'),
                      'imageUrl': TextEditingController(
                          text:
                              'https://images.unsplash.com/photo-1523362628745-0c100150b504'),
                    });
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: const Color(0xff6D0457),
                        style: BorderStyle.solid),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add, color: Color(0xff6D0457), size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Add another row',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xff6D0457),
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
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
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sales channels',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: Color(0xff2D150F),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Checkbox(
                      value: true,
                      onChanged: (_) {},
                      activeColor: const Color(0xff6D0457)),
                  const Text('Marketplace',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(width: 32),
                  Checkbox(
                      value: true,
                      onChanged: (_) {},
                      activeColor: const Color(0xff6D0457)),
                  const Text('Point of sale',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${manualRows.length} products',
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.grey),
            ),
            Row(
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black87,
                    side: BorderSide(color: marketCardEdge),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 14),
                  ),
                  onPressed: () => setState(() => isAddingProduct = false),
                  child: const Text('Cancel',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
                const SizedBox(width: 16),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xff6D0457),
                    side: const BorderSide(color: Color(0xff6D0457)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 14),
                  ),
                  onPressed: () {
                    Get.snackbar('Draft Saved', 'Products saved as draft.');
                    setState(() => isAddingProduct = false);
                  },
                  child: const Text('Save as draft',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff6D0457),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 14),
                    elevation: 0,
                  ),
                  onPressed: () async {
                    for (final row in manualRows) {
                      final name = row['name']?.text.trim() ?? 'Product';
                      final sku = row['sku']?.text.trim() ?? 'SKU-001';
                      final category =
                          row['category']?.text.trim() ?? 'General';
                      final price =
                          double.tryParse(row['price']?.text ?? '100') ?? 100.0;
                      final stock =
                          int.tryParse(row['stock']?.text ?? '10') ?? 10;
                      final imgUrl = row['imageUrl']?.text.trim() ?? '';

                      await DatabaseHelper.instance.saveProduct({
                        'id':
                            'p_${DateTime.now().millisecondsSinceEpoch}_${row['sku']?.text}',
                        'name': name,
                        'unit': sku,
                        'category': category,
                        'pricePaise': (price * 100).round(),
                        'stock': stock,
                        'imageUrl': imgUrl,
                        'icon': '☕',
                      });
                    }
                    Get.snackbar('Products Added',
                        '${manualRows.length} new products added successfully!');
                    setState(() => isAddingProduct = false);
                    await loadProducts();
                  },
                  child: Text(
                    'Add ${manualRows.length} products',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildImportJsonView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: marketCardEdge),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Paste a single JSON object or an array of products.',
                    style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                        fontSize: 14),
                  ),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xff6D0457),
                          side: const BorderSide(color: Color(0xff6D0457)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () =>
                            Get.snackbar('Upload JSON', 'File picker opened.'),
                        icon: const Icon(Icons.upload, size: 16),
                        label: const Text('Upload .json',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xff6D0457),
                          side: const BorderSide(color: Color(0xff6D0457)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () => Get.snackbar('Download Sample',
                            'Sample JSON template downloaded.'),
                        icon: const Icon(Icons.download, size: 16),
                        label: const Text('Download sample',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: TextField(
                  controller: jsonInputController,
                  maxLines: 6,
                  style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                      color: Color(0xff420037),
                      height: 1.5),
                  decoration: const InputDecoration(border: InputBorder.none),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xff6D0457),
                      side: const BorderSide(color: Color(0xff6D0457)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      try {
                        jsonDecode(jsonInputController.text);
                        Get.snackbar('Validated',
                            'JSON is successfully parsed and valid!');
                      } catch (e) {
                        Get.snackbar('Invalid JSON', e.toString());
                      }
                    },
                    child: const Text('Validate JSON',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 16),
                  const Icon(Icons.check_circle, color: Colors.green, size: 20),
                  const SizedBox(width: 6),
                  const Text('Valid JSON format',
                      style: TextStyle(
                          color: Colors.green, fontWeight: FontWeight.bold)),
                ],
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
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Import preview',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: Color(0xff2D150F))),
              const SizedBox(height: 16),
              Table(
                columnWidths: const {
                  0: FlexColumnWidth(2),
                  1: FlexColumnWidth(1.5),
                  2: FlexColumnWidth(2),
                  3: FlexColumnWidth(1.2),
                  4: FlexColumnWidth(1.2),
                  5: FlexColumnWidth(1.2),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  TableRow(
                    decoration: BoxDecoration(color: Colors.grey.shade50),
                    children: const [
                      Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Product',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey))),
                      Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('SKU',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey))),
                      Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Category',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey))),
                      Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Price',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey))),
                      Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Stock',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey))),
                      Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Status',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey))),
                    ],
                  ),
                  _importPreviewRow('Mineral Water 1L', 'VND-BEV-001',
                      'Beverages', '₹20', '100'),
                  _importPreviewRow(
                      'Espresso', 'ES-101', 'Hot coffee', '₹90', '30'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Text('Duplicate SKUs',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(width: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: marketCardEdge),
                  ),
                  child: const Row(
                    children: [
                      Text('Skip existing',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13)),
                      SizedBox(width: 12),
                      Icon(Icons.keyboard_arrow_down,
                          size: 18, color: Colors.grey),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black87,
                    side: BorderSide(color: marketCardEdge),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 14),
                  ),
                  onPressed: () => setState(() => isAddingProduct = false),
                  child: const Text('Cancel',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff6D0457),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 14),
                    elevation: 0,
                  ),
                  onPressed: () async {
                    try {
                      final decoded = jsonDecode(jsonInputController.text);
                      final List items = decoded is List ? decoded : [decoded];
                      for (final item in items) {
                        final priceNum =
                            item['price'] ?? item['costPrice'] ?? 100;
                        final stockNum =
                            item['stock'] ?? item['stockQuantity'] ?? 10;
                        await DatabaseHelper.instance.saveProduct({
                          'id':
                              'p_${DateTime.now().millisecondsSinceEpoch}_${item['sku']}',
                          'name': item['name'] ?? 'Product',
                          'unit': item['sku'] ?? 'SKU-001',
                          'category': item['category'] ?? 'General',
                          'pricePaise':
                              ((priceNum is num ? priceNum : 100) * 100)
                                  .round(),
                          'stock': stockNum is num ? stockNum.toInt() : 10,
                          'imageUrl': item['imageUrl'] ?? '',
                          'icon': '☕',
                        });
                      }
                      Get.snackbar('Import Successful',
                          '${items.length} products imported via JSON!');
                      setState(() => isAddingProduct = false);
                      await loadProducts();
                    } catch (e) {
                      Get.snackbar('Import Error', e.toString());
                    }
                  },
                  child: const Text('Import products',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _productTabItem(String title, int index) {
    final isSelected = productTabSelectedIndex == index;
    return InkWell(
      onTap: () => setState(() => productTabSelectedIndex = index),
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

  Widget _addModeTab(String title, int index) {
    final isSelected = addModeIndex == index;
    return InkWell(
      onTap: () => setState(() => addModeIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xffF8EEEE) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border:
              isSelected ? Border.all(color: const Color(0xff6D0457)) : null,
        ),
        child: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: isSelected ? const Color(0xff6D0457) : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }

  TableRow _productTableRow(
    String name,
    String sku,
    String category,
    String price,
    String stock,
    String status,
    Color statusColor, {
    String? imageUrl,
    String? fallbackIcon,
    Color? stockBadgeColor,
    Color? stockTextColor,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    return TableRow(
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xffE5D8CC)))),
      children: [
        const Padding(
            padding: EdgeInsets.all(14),
            child: Checkbox(value: false, onChanged: null)),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: imageUrl != null && imageUrl.isNotEmpty
                      ? Image.network(
                          resolveImageUrl(imageUrl),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(
                            child: Text(fallbackIcon ?? '☕',
                                style: const TextStyle(fontSize: 22)),
                          ),
                        )
                      : Center(
                          child: Text(fallbackIcon ?? '☕',
                              style: const TextStyle(fontSize: 22)),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: Color(0xff2D150F))),
                  const SizedBox(height: 2),
                  Text(sku,
                      style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Text(category,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Color(0xff2D150F))),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Text(price,
              style: const TextStyle(
                  fontWeight: FontWeight.w900, color: Color(0xff2D150F))),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: stockBadgeColor != null
              ? Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: stockBadgeColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(stock,
                      style: TextStyle(
                          color: stockTextColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12)),
                )
              : Text(stock,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Color(0xff2D150F))),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(status,
                style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12),
                textAlign: TextAlign.center),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined,
                    size: 18, color: Color(0xff6D0457)),
                onPressed: onEdit,
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline,
                    size: 18, color: Colors.red),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ],
    );
  }

  TableRow _manualRow(Map<String, TextEditingController> row, int index) {
    return TableRow(
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xffE5D8CC)))),
      children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              SizedBox(
                width: 36,
                height: 36,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: row['imageUrl']?.text != null &&
                          row['imageUrl']!.text.isNotEmpty
                      ? Image.network(
                          resolveImageUrl(row['imageUrl']!.text),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(
                              child: Text('☕', style: TextStyle(fontSize: 16))),
                        )
                      : const Center(
                          child: Text('☕', style: TextStyle(fontSize: 16))),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(10),
          child: TextField(
            controller: row['name'],
            decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(10),
          child: TextField(
            controller: row['sku'],
            decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(10),
          child: TextField(
            controller: row['category'],
            decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(10),
          child: TextField(
            controller: row['price'],
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(10),
          child: TextField(
            controller: row['stock'],
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              IconButton(
                icon:
                    const Icon(Icons.copy, size: 16, color: Color(0xff6D0457)),
                onPressed: () {
                  setState(() {
                    manualRows.insert(
                      index + 1,
                      {
                        'name': TextEditingController(text: row['name']?.text),
                        'sku': TextEditingController(
                            text: '${row['sku']?.text}-dup'),
                        'category':
                            TextEditingController(text: row['category']?.text),
                        'price':
                            TextEditingController(text: row['price']?.text),
                        'stock':
                            TextEditingController(text: row['stock']?.text),
                        'imageUrl':
                            TextEditingController(text: row['imageUrl']?.text),
                      },
                    );
                  });
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline,
                    size: 16, color: Colors.red),
                onPressed: () {
                  if (manualRows.length > 1) {
                    setState(() {
                      manualRows.removeAt(index);
                    });
                  } else {
                    Get.snackbar('Action Restricted',
                        'At least one product row is required.');
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  TableRow _importPreviewRow(
      String name, String sku, String category, String price, String stock) {
    return TableRow(
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xffE5D8CC)))),
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                    child: Text('☕', style: TextStyle(fontSize: 18))),
              ),
              const SizedBox(width: 10),
              Text(name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, color: Color(0xff2D150F))),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(sku,
              style: TextStyle(
                  color: Colors.grey.shade700, fontWeight: FontWeight.w500)),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(category,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Color(0xff2D150F))),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(price,
              style: const TextStyle(
                  fontWeight: FontWeight.w900, color: Color(0xff2D150F))),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(stock,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Color(0xff2D150F))),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text('Ready',
                style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 12),
                textAlign: TextAlign.center),
          ),
        ),
      ],
    );
  }
}
