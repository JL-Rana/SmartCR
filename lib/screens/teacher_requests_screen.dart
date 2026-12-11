import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/class_request_service.dart';
import '../widgets/status_chip.dart';
import 'request_details_screen.dart';

class TeacherRequestsScreen extends StatefulWidget {
  const TeacherRequestsScreen({super.key});

  @override
  State<TeacherRequestsScreen> createState() => _TeacherRequestsScreenState();
}

class _TeacherRequestsScreenState extends State<TeacherRequestsScreen> {
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream;

  @override
  void initState() {
    super.initState();
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email != null) {
      _stream = ClassRequestService().teacherRequestsStream(email);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Class Requests')),
      body: SafeArea(
        child: _stream == null
            ? const _CenterMessage(
                'Could not find your email. Please log in again.')
            : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _stream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _CenterMessage(
                      ClassRequestService.errorMessage(snapshot.error!),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data!.docs.toList();
                  if (docs.isEmpty) {
                    return const _CenterMessage(
                        'No class requests assigned to you yet.');
                  }

                  // pending আগে, তারপর তারিখ অনুযায়ী (নতুন আগে)
                  docs.sort((a, b) {
                    final aPending = a.data()['status'] == 'pending' ? 0 : 1;
                    final bPending = b.data()['status'] == 'pending' ? 0 : 1;
                    if (aPending != bPending) return aPending - bPending;
                    final aDate = (a.data()['classDate'] ?? '') as String;
                    final bDate = (b.data()['classDate'] ?? '') as String;
                    return bDate.compareTo(aDate);
                  });

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          return _RequestCard(
                            data: doc.data(),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      RequestDetailsScreen(requestId: doc.id),
                                ),
                              );
                            },
                          );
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

class _RequestCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onTap;

  const _RequestCard({required this.data, required this.onTap});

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
        onTap: onTap,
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
                  StatusChip(status: field('status')),
                ],
              ),
              const SizedBox(height: 12),
              Text('CR: ${field('crName')}'),
              const SizedBox(height: 4),
              Text('Date: ${field('classDate')}'),
              const SizedBox(height: 4),
              Text('Time: ${field('startTime')} - ${field('endTime')}'),
              const SizedBox(height: 4),
              Text('Room: ${field('roomNumber')}'),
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