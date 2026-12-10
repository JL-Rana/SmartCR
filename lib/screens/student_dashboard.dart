import 'package:flutter/material.dart';

import '../widgets/dashboard_scaffold.dart';

class StudentDashboard extends StatelessWidget {
  final String name;
  final String role;

  const StudentDashboard({super.key, required this.name, required this.role});

  @override
  Widget build(BuildContext context) {
    return DashboardScaffold(title: 'Student Dashboard', name: name, role: role);
  }
}