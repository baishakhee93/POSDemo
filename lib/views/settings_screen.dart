import 'package:flutter/material.dart';
import '../api/api_client.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('POS API settings')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Backend API URL'),
          SelectableText(ApiClient.instance.baseUrl),
          const SizedBox(height: 16),
          const Text(
            'Set the server URL with --dart-define=POS_API_URL=https://your-api.example/api/v1 when building or running the app.',
          ),
        ],
      ),
    );
  }
}
