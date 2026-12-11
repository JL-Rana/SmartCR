import 'package:flutter/material.dart';

import '../widgets/dashboard_scaffold.dart';
import 'enroll_course_screen.dart';

class StudentDashboard extends StatelessWidget {
  final String name;
  final String role;

  const StudentDashboard({super.key, required this.name, required this.role});

  @override
  Widget build(BuildContext context) {
    return DashboardScaffold(
      title: 'Student Dashboard',
      name: name,
      role: role,
      extra: FilledButton.icon(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const EnrollCourseScreen(),
            ),
          );
        },
        icon: const Icon(Icons.how_to_reg_outlined),
        label: const Text('Enroll in Course'),
      ),
    );
  }
}