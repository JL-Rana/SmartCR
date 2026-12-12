import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class DashboardScaffold extends StatelessWidget {
  final String title;
  final String name;
  final String role;

  /// ঐচ্ছিক: Logout বাটনের আগে অতিরিক্ত কিছু দেখাতে চাইলে (যেমন CR-এর বাটন)।
  final Widget? extra;

  const DashboardScaffold({
    super.key,
    required this.title,
    required this.name,
    required this.role,
    this.extra,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SmartCR'),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              elevation: 0,
              color: colors.surfaceContainerHighest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.school, size: 64, color: colors.primary),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    Text('Name: $name',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text('Role: $role',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 32),
                    if (extra != null) ...[
                      extra!,
                      const SizedBox(height: 12),
                    ],
                    FilledButton.icon(
                      onPressed: () {
                        // CR যদি Student Dashboard-এর মতো উপরে খোলা কোনো screen থেকে
                        // logout করে, আগে সব screen বন্ধ করে প্রথম screen-এ ফিরি,
                        // তারপর logout। নইলে logout-এর পরও পুরোনো screen খোলা থেকে যেত।
                        Navigator.of(context).popUntil((route) => route.isFirst);
                        AuthService().logout();
                      },
                      icon: const Icon(Icons.logout),
                      label: const Text('Logout'),
                    ),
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