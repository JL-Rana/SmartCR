import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/enrollment_service.dart';
import '../widgets/status_chip.dart';

class StudentMyCoursesScreen extends StatefulWidget {
  const StudentMyCoursesScreen({super.key});

  @override
  State<StudentMyCoursesScreen> createState() => _StudentMyCoursesScreenState();
}

class _StudentMyCoursesScreenState extends State<StudentMyCoursesScreen> {
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _stream = EnrollmentService().studentRequestsStream(uid);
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
                      EnrollmentService.errorMessage(snapshot.error!),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data!.docs.toList();
                  if (docs.isEmpty) {
                    return const _CenterMessage(
                      'You have not requested any course yet.\n'
                      'Use "Enroll in Course" on the dashboard.',
                    );
                  }

                  // A: শুধু approved
                  final approved = docs
                      .where((d) => d.data()['status'] == 'approved')
                      .toList();
                  approved.sort((a, b) {
                    final aName = (a.data()['courseName'] ?? '') as String;
                    final bName = (b.data()['courseName'] ?? '') as String;
                    return aName.toLowerCase().compareTo(bName.toLowerCase());
                  });

                  // B: pending ও rejected (approved ছাড়া বাকি সব)
                  final others = docs
                      .where((d) => d.data()['status'] != 'approved')
                      .toList();
                  final now = DateTime.now().millisecondsSinceEpoch;
                  int timeOf(QueryDocumentSnapshot<Map<String, dynamic>> d) {
                    final ts = d.data()['createdAt'];
                    return ts is Timestamp ? ts.millisecondsSinceEpoch : now;
                  }

                  others.sort((a, b) {
                    final aPending = a.data()['status'] == 'rejected' ? 1 : 0;
                    final bPending = b.data()['status'] == 'rejected' ? 1 : 0;
                    if (aPending != bPending) return aPending - bPending;
                    return timeOf(b).compareTo(timeOf(a));
                  });

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          const _SectionTitle('Approved Courses'),
                          if (approved.isEmpty)
                            const _EmptyNote('No approved courses yet.'),
                          for (final doc in approved)
                            _ApprovedCard(data: doc.data()),
                          const SizedBox(height: 16),
                          const _SectionTitle('My Requests'),
                          if (others.isEmpty)
                            const _EmptyNote(
                                'No pending or rejected requests.'),
                          for (final doc in others)
                            _RequestCard(data: doc.data()),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  final String text;

  const _EmptyNote(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(text),
    );
  }
}

/// A. Approved course card
class _ApprovedCard extends StatelessWidget {
  final Map<String, dynamic> data;

  const _ApprovedCard({required this.data});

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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              field('courseName'),
              style:
                  textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text('Code: ${field('courseCode')}'),
            const SizedBox(height: 4),
            Text('CR: ${field('crName')}'),
            const SizedBox(height: 4),
            Text('Department: ${field('department')}'),
          ],
        ),
      ),
    );
  }
}

/// B. Pending / Rejected request card
class _RequestCard extends StatelessWidget {
  final Map<String, dynamic> data;

  const _RequestCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    String field(String key) => (data[key] ?? '') as String;

    final status = field('status');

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
                    field('courseName'),
                    style: textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                StatusChip(status: status),
              ],
            ),
            const SizedBox(height: 12),
            Text('Code: ${field('courseCode')}'),
            const SizedBox(height: 4),
            Text('CR: ${field('crName')}'),
            if (status == 'rejected') ...[
              const SizedBox(height: 8),
              Text(
                'Rejected. You can request again from Enroll in Course.',
                style: TextStyle(color: colors.error),
              ),
            ],
          ],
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