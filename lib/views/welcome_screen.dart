import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'login_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cards = [
      _RoleCard(
        title: 'Super Admin',
        subtitle: 'Review vendor and user accounts',
        icon: Icons.admin_panel_settings,
        color: const Color(0xff420037),
        onTap: () => Get.toNamed('/admin'),
      ),
      _RoleCard(
        title: 'Vendor',
        subtitle: 'Manage your store, products and orders',
        icon: Icons.storefront,
        color: const Color(0xff6D0457),
        onTap: () => Get.toNamed('/vendor'),
      ),
      _RoleCard(
        title: 'User',
        subtitle: 'Browse products and track orders',
        icon: Icons.shopping_cart,
        color: const Color(0xff3B8D4C),
        onTap: () => Get.toNamed('/account'),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('BaishakheeMarket · Portal Selection')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1050),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth - 40;
              final cardWidth = width >= 760 ? (width - 32) / 3 : width;
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Choose your portal',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Vendor and User accounts can register from their portal. '
                    'Use API sign-in for the server-backed POS account.',
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      for (final card in cards)
                        SizedBox(width: cardWidth, child: card),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton(
                      onPressed: () => Get.to(() => LoginScreen()),
                      child: const Text('POS API sign-in'),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 280,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF8EE),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: color.withValues(alpha: 0.1),
              child: Icon(icon, size: 36, color: color),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onTap,
              label: Text('Open $title'),
              icon: const Icon(Icons.arrow_forward),
            ),
          ],
        ),
      ),
    );
  }
}
