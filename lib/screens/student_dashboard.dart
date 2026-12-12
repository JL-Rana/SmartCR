import 'package:flutter/material.dart';

import '../widgets/dashboard_scaffold.dart';
import '../widgets/student_today_classes_section.dart';
import 'enroll_course_screen.dart';
import 'student_my_courses_screen.dart';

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
      extra: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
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
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const StudentMyCoursesScreen(),
                ),
              );
            },
            icon: const Icon(Icons.library_books_outlined),
            label: const Text('My Courses'),
          ),
          const SizedBox(height: 24),
          const StudentTodayClassesSection(),
        ],
      ),
    );
  }
}