import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../viewmodels/sales_viewmodel.dart';

class SalesHistoryScreen extends StatelessWidget {
  SalesHistoryScreen({super.key}) {
    salesVm.loadOrders();
  }

  final SalesViewModel salesVm = Get.put(SalesViewModel());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales History'),
        backgroundColor: const Color(0xff420037),
        foregroundColor: Colors.white,
      ),
      body: Obx(() {
        if (salesVm.orders.isEmpty) {
          return const Center(
            child: Text(
              'No recent sales orders in this session.',
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
          );
        }
        return ListView.builder(
          itemCount: salesVm.orders.length,
          itemBuilder: (context, index) {
            final order = salesVm.orders[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xff420037),
                  child: Icon(Icons.receipt, color: Colors.white),
                ),
                title: Text(
                  order.orderId,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Customer: ${order.payerName ?? 'Walk-in'} • Mode: ${order.paymentMode}',
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${order.amount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xff420037),
                      ),
                    ),
                    Text(
                      order.paymentStatus,
                      style: const TextStyle(color: Colors.green, fontSize: 12),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }),
    );
  }
}
