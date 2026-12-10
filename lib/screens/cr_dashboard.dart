import 'package:flutter/material.dart';

import '../widgets/dashboard_scaffold.dart';
import 'create_class_request_screen.dart';

class CrDashboard extends StatelessWidget {
  final String name;
  final String role;

  const CrDashboard({super.key, required this.name, required this.role});

  @override
  Widget build(BuildContext context) {
    return DashboardScaffold(
      title: 'CR Dashboard',
      name: name,
      role: role,
      extra: FilledButton.icon(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const CreateClassRequestScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add_circle_outline),
        label: const Text('Create Class Request'),
      ),
    );
  }
}