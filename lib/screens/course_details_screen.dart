import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/class_request_service.dart';
import '../widgets/status_chip.dart';
import 'create_class_request_screen.dart';

class CourseDetailsScreen extends StatefulWidget {
  final String courseId;
  final String courseName;
  final String courseCode;
  final String teacherEmail;
  final String department;

  const CourseDetailsScreen({
    super.key,
    required this.courseId,
    required this.courseName,
    required this.courseCode,
    required this.teacherEmail,
    required this.department,
  });

  @override
  State<CourseDetailsScreen> createState() => _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends State<CourseDetailsScreen> {
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _stream = ClassRequestService().courseRequestsStream(
        courseId: widget.courseId,
        crUid: uid,
      );
    }
  }

  void _openCreateRequest() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateClassRequestScreen(
          courseId: widget.courseId,
          courseName: widget.courseName,
          teacherEmail: widget.teacherEmail,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Course Details')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: _stream == null
                ? const _Message('You are not logged in. Please log in again.')
                : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _stream,
                    builder: (context, snapshot) {
                      // উপরের অংশ: course-এর তথ্য, বাটন, শিরোনাম
                      final children = <Widget>[
                        _CourseInfoCard(
                          courseName: widget.courseName,
                          courseCode: widget.courseCode,
                          teacherEmail: widget.teacherEmail,
                          department: widget.department,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _openCreateRequest,
                          icon: const Icon(Icons.event_available_outlined),
                          label: const Text('Create Class Request'),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Class Request History',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                      ];

                      // নিচের অংশ: loading / error / খালি / তালিকা
                      if (snapshot.hasError) {
                        children.add(_Message(
                          ClassRequestService.errorMessage(snapshot.error!),
                        ));
                      } else if (!snapshot.hasData) {
                        children.add(const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        ));
                      } else {
                        final docs = snapshot.data!.docs.toList();

                        if (docs.isEmpty) {
                          children.add(const _Message(
                            'No class requests yet.\n'
                            'Tap "Create Class Request" to send your first one.',
                          ));
                        } else {
                          // তারিখ অনুযায়ী নতুন আগে; একই তারিখে দেরির সময় আগে
                          docs.sort((a, b) {
                            final aDate = (a.data()['classDate'] ?? '') as String;
                            final bDate = (b.data()['classDate'] ?? '') as String;
                            final byDate = bDate.compareTo(aDate);
                            if (byDate != 0) return byDate;
                            final aStart = (a.data()['startTime'] ?? '') as String;
                            final bStart = (b.data()['startTime'] ?? '') as String;
                            return bStart.compareTo(aStart);
                          });

                          for (final doc in docs) {
                            children.add(_RequestCard(data: doc.data()));
                          }
                        }
                      }

                      return ListView(
                        padding: const EdgeInsets.all(16),
                        children: children,
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}

class _CourseInfoCard extends StatelessWidget {
  final String courseName;
  final String courseCode;
  final String teacherEmail;
  final String department;

  const _CourseInfoCard({
    required this.courseName,
    required this.courseCode,
    required this.teacherEmail,
    required this.department,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colors.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              courseName,
              style:
                  textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text('Course Code: $courseCode'),
            const SizedBox(height: 4),
            Text('Teacher Email: $teacherEmail'),
            const SizedBox(height: 4),
            Text('Department: $department'),
          ],
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final Map<String, dynamic> data;

  const _RequestCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    String field(String key) => (data[key] ?? '') as String;

    // পুরনো request-এ কোনো field না থাকলে "-" দেখাই
    String show(String key) => field(key).isEmpty ? '-' : field(key);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: colors.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    show('classDate'),
                    style: textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                // pending = কমলা, approved = সবুজ, rejected = লাল
                StatusChip(status: field('status')),
              ],
            ),
            const SizedBox(height: 12),
            Text('Time: ${show('startTime')} – ${show('endTime')}'),
            const SizedBox(height: 4),
            Text('Building: ${show('buildingName')}'),
            const SizedBox(height: 4),
            Text('Room: ${show('roomNumber')}'),
            const SizedBox(height: 4),
            Text('Teacher: ${show('teacherEmail')}'),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String message;

  const _Message(this.message);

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