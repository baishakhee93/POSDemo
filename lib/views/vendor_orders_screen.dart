import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../database/database_helper.dart';

class VendorOrdersScreen extends StatefulWidget {
  const VendorOrdersScreen({super.key});

  @override
  State<VendorOrdersScreen> createState() => _VendorOrdersScreenState();
}

class _VendorOrdersScreenState extends State<VendorOrdersScreen> {
  List<Map<String, dynamic>> orders = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadOrders();
  }

  Future<void> loadOrders() async {
    setState(() => isLoading = true);
    final list = await DatabaseHelper.instance.getOrders();
    if (!mounted) return;
    setState(() {
      orders = list
          .where(
            (order) =>
                order['paymentMode'] == 'CASH_ON_DELIVERY' ||
                order['paymentMode'] == 'UPI',
          )
          .toList();
      isLoading = false;
    });
  }

  void updateOrderStatus(String orderId, String newStatus) async {
    await DatabaseHelper.instance.updateFulfillment(orderId, newStatus);
    if (!mounted) return;
    loadOrders();
    Get.snackbar(
      'Order Updated',
      'Order #$orderId status changed to $newStatus',
      backgroundColor: Colors.green,
      colorText: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff420037),
        foregroundColor: Colors.white,
        title: const Text('Vendor Stages 3 & 4: Receive & Fulfill Orders'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : orders.isEmpty
              ? const Center(
                  child: Text(
                    'No orders received yet.',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final o = orders[index];
                    final orderId = o['orderId'] as String;
                    final amount = o['amount'] as num;
                    final payerName = o['payerName'] ?? 'Walk-in Customer';
                    final status = (o['fulfillmentStatus'] ??
                        o['paymentStatus']) as String;
                    final mode = o['paymentMode'] as String;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Order: #${orderId.substring(0, 8)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Chip(
                                  label: Text(
                                    status,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  backgroundColor: status == 'PAID'
                                      ? Colors.green
                                      : const Color(0xff420037),
                                ),
                              ],
                            ),
                            const Divider(height: 16),
                            Text(
                              'Customer: $payerName',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Amount: ₹${amount.toStringAsFixed(2)} ($mode)',
                              style: const TextStyle(color: Colors.grey),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton(
                                  onPressed: status == 'PACKED' ||
                                          status == 'SHIPPED' ||
                                          status == 'DELIVERED'
                                      ? null
                                      : () =>
                                          updateOrderStatus(orderId, 'PACKED'),
                                  child: const Text('Pack Order'),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xff420037),
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed:
                                      status != 'PACKED' && status != 'SHIPPED'
                                          ? null
                                          : () => updateOrderStatus(
                                              orderId,
                                              status == 'SHIPPED'
                                                  ? 'DELIVERED'
                                                  : 'SHIPPED'),
                                  child: Text(status == 'SHIPPED'
                                      ? 'Mark delivered'
                                      : 'Mark shipped'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
