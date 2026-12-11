import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/course_service.dart';
import 'course_details_screen.dart';

class MyCoursesScreen extends StatefulWidget {
  const MyCoursesScreen({super.key});

  @override
  State<MyCoursesScreen> createState() => _MyCoursesScreenState();
}

class _MyCoursesScreenState extends State<MyCoursesScreen> {
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _stream = CourseService().myCoursesStream(uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Courses')),
      body: SafeArea(
        child: _stream == null
            ? const _CenterMessage('You are not logged in. Please log in again.')
            : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _stream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _CenterMessage(
                      CourseService.errorMessage(snapshot.error!),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data!.docs.toList();
                  if (docs.isEmpty) {
                    return const _CenterMessage(
                      'You have not created any course yet.\n'
                      'Use "Add New Course" on the dashboard.',
                    );
                  }

                  // Course Name অনুযায়ী সাজাই
                  docs.sort((a, b) {
                    final aName = (a.data()['courseName'] ?? '') as String;
                    final bName = (b.data()['courseName'] ?? '') as String;
                    return aName.toLowerCase().compareTo(bName.toLowerCase());
                  });

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          return _CourseCard(courseId: doc.id, data: doc.data());
                        },
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  final String courseId;
  final Map<String, dynamic> data;

  const _CourseCard({required this.courseId, required this.data});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    String field(String key) => (data[key] ?? '') as String;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: colors.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        // card-এর যেকোনো জায়গায় ট্যাপ করলে Course Details খোলে
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CourseDetailsScreen(
                courseId: courseId,
                courseName: field('courseName'),
                courseCode: field('courseCode'),
                teacherEmail: field('teacherEmail'),
                department: field('department'),
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      field('courseName'),
                      style: textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 12),
              Text('Code: ${field('courseCode')}'),
              const SizedBox(height: 4),
              Text('Teacher: ${field('teacherEmail')}'),
              const SizedBox(height: 4),
              Text('Department: ${field('department')}'),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterMessage extends StatelessWidget {
  final String message;

  const _CenterMessage(this.message);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}