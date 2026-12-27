import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class VendorPayoutsScreen extends StatelessWidget {
  const VendorPayoutsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payouts')),
      body: FutureBuilder<List<Json>>(
        future: DatabaseHelper.instance.getOrders(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Could not load local order totals.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snapshot.data!.where(
            (order) =>
                order['paymentMode'] == 'CASH_ON_DELIVERY' ||
                order['paymentMode'] == 'UPI',
          );
          final total = orders.fold<num>(
            0,
            (sum, order) => sum + (order['amount'] as num),
          );
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: const Text('Demo marketplace order value'),
                  subtitle: Text(
                    '₹${total.toStringAsFixed(2)} across ${orders.length} orders',
                  ),
                ),
              ),
              const ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('No settlements available'),
                subtitle: Text(
                  'Live payouts require a connected settlement service.',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
