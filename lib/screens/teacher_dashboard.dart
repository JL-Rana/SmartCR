
import 'package:flutter/material.dart';

import '../widgets/dashboard_scaffold.dart';
import 'teacher_requests_screen.dart';

class TeacherDashboard extends StatelessWidget {
  final String name;
  final String role;

  const TeacherDashboard({
    super.key,
    required this.name,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardScaffold(
      title: 'Teacher Dashboard',
      name: name,
      role: role,
      extra: FilledButton.icon(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const TeacherRequestsScreen(),
            ),
          );
        },
        icon: const Icon(Icons.list_alt),
        label: const Text('View Class Requests'),
      ),
    );
  }
}
