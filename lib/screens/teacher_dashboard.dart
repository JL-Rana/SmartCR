import 'package:flutter/material.dart';

import '../widgets/dashboard_scaffold.dart';

class TeacherDashboard extends StatelessWidget {
  final String name;
  final String role;

  const TeacherDashboard({super.key, required this.name, required this.role});

  @override
  Widget build(BuildContext context) {
    return DashboardScaffold(title: 'Teacher Dashboard', name: name, role: role);
  }
}