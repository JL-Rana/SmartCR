import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../constants/academic_info.dart';
import '../services/auth_service.dart';
import 'complete_profile_screen.dart';
import 'cr_dashboard.dart';
import 'login_screen.dart';
import 'student_dashboard.dart';
import 'teacher_dashboard.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        final user = authSnapshot.data;
        if (user == null) {
          return const LoginScreen();
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
          builder: (context, userSnapshot) {
            if (userSnapshot.hasError) {
              return const _LoadingScreen(
                message: 'Could not load your profile.',
                showLogout: true,
              );
            }

            if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
              return const _LoadingScreen(
                message: 'Setting up your account...',
                showLogout: true,
              );
            }

            final data = userSnapshot.data!.data()!;
            final name = (data['name'] ?? '') as String;
            final role = (data['role'] ?? '') as String;
            final department = (data['department'] ?? '') as String;
            final season = (data['season'] ?? '') as String;

            // পুরনো CR/Student account-এ Department/Season না থাকলে আগে সেটা নিই
            if (roleNeedsAcademicInfo(role) &&
                (department.isEmpty || season.isEmpty)) {
              return const CompleteProfileScreen();
            }

            switch (role) {
              case 'CR':
                return CrDashboard(name: name, role: role);
              case 'Teacher':
                return TeacherDashboard(name: name, role: role);
              case 'Student':
                return StudentDashboard(name: name, role: role);
              default:
                return const _LoadingScreen(
                  message: 'Unknown user role.',
                  showLogout: true,
                );
            }
          },
        );
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  final String? message;
  final bool showLogout;

  const _LoadingScreen({this.message, this.showLogout = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            if (message != null) ...[
              const SizedBox(height: 16),
              Text(message!),
            ],
            if (showLogout) ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => AuthService().logout(),
                child: const Text('Logout'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}