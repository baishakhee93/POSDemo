import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'vendor_dashboard_screen.dart';

class VendorStoreSetupScreen extends StatefulWidget {
  const VendorStoreSetupScreen({super.key});

  @override
  State<VendorStoreSetupScreen> createState() => _VendorStoreSetupScreenState();
}

class _VendorStoreSetupScreenState extends State<VendorStoreSetupScreen> {
  final storeNameController = TextEditingController(
    text: 'Baishakhee Retail Store',
  );
  final storeAddressController = TextEditingController(
    text: '#42, Market Square, Jamshedpur',
  );
  final gstController = TextEditingController(text: '20AAAAA0000A1Z5');
  final fssaiController = TextEditingController(text: '10020021000555');
  final bankAccController = TextEditingController(text: '98765432109876');
  final ifscController = TextEditingController(text: 'BARB0JAMSHE');

  bool isLoading = false;
  bool isSaved = false;

  @override
  void initState() {
    super.initState();
    _loadSetup();
  }

  Future<void> _loadSetup() async {
    final prefs = await SharedPreferences.getInstance();
    storeNameController.text =
        prefs.getString('vendor.store.name') ?? 'Baishakhee Retail Store';
    storeAddressController.text = prefs.getString('vendor.store.address') ??
        '#42, Market Square, Jamshedpur';
    gstController.text =
        prefs.getString('vendor.store.gst') ?? '20AAAAA0000A1Z5';
    fssaiController.text =
        prefs.getString('vendor.store.fssai') ?? '10020021000555';
    bankAccController.text =
        prefs.getString('vendor.store.bank') ?? '98765432109876';
    ifscController.text = prefs.getString('vendor.store.ifsc') ?? 'BARB0JAMSHE';
    setState(() {});
  }

  Future<void> _save() async {
    setState(() => isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('vendor.store.name', storeNameController.text);
      await prefs.setString(
          'vendor.store.address', storeAddressController.text);
      await prefs.setString('vendor.store.gst', gstController.text);
      await prefs.setString('vendor.store.fssai', fssaiController.text);
      await prefs.setString('vendor.store.bank', bankAccController.text);
      await prefs.setString('vendor.store.ifsc', ifscController.text);

      setState(() {
        isLoading = false;
        isSaved = true;
      });
      Get.snackbar(
          'Store Setup', 'Store profile and KYC updated successfully.');
    } catch (e) {
      setState(() => isLoading = false);
      Get.snackbar('Save Error', e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vendor Store Setup & KYC'),
        backgroundColor: const Color(0xff420037),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Stage 1: Store Setup & Statutory KYC',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xff420037),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Complete your store profile and regulatory details to start selling on BaishakheeMarket.',
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: storeNameController,
                      decoration: const InputDecoration(
                        labelText: 'Store / Business Name',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.store),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: storeAddressController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Store Pickup / Warehouse Address',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.location_on),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: gstController,
                            decoration: const InputDecoration(
                              labelText: 'GSTIN Number',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.badge),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: fssaiController,
                            decoration: const InputDecoration(
                              labelText: 'FSSAI License (Groceries/Food)',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.verified),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: bankAccController,
                            decoration: const InputDecoration(
                              labelText: 'Bank Account Number',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.account_balance),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: ifscController,
                            decoration: const InputDecoration(
                              labelText: 'IFSC Code',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.code),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff420037),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: isLoading ? null : _save,
                      child: isLoading.obs.value
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              'Save Store & KYC',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                    ),
                    if (isSaved) ...[
                      const SizedBox(height: 16),
                      const Text(
                        '✓ Store setup completed successfully!',
                        style: TextStyle(
                            color: Colors.green, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VendorDashboardHub extends StatelessWidget {
  const VendorDashboardHub({super.key, this.onSignOut});
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    return VendorDashboardScreen(onSignOut: onSignOut);
  }
}
