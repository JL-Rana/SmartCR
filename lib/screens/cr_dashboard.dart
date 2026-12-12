import 'package:flutter/material.dart';

import '../widgets/dashboard_scaffold.dart';
import 'add_course_screen.dart';
import 'enrollment_requests_screen.dart';
import 'my_courses_screen.dart';

class CrDashboard extends StatelessWidget {
  final String name;
  final String role;

  const CrDashboard({
    super.key,
    required this.name,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardScaffold(
      title: 'CR Dashboard',
      name: name,
      role: role,
      extra: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const MyCoursesScreen(),
                ),
              );
            },
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('My Courses'),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AddCourseScreen(),
                ),
              );
            },
            icon: const Icon(Icons.add_box_outlined),
            label: const Text('Add New Course'),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const EnrollmentRequestsScreen(),
                ),
              );
            },
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Enrollment Requests'),
          ),
        ],
      ),
    );
  }
}