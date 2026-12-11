import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/class_request_service.dart';

class TodayClassesSection extends StatefulWidget {
  const TodayClassesSection({super.key});

  @override
  State<TodayClassesSection> createState() => _TodayClassesSectionState();
}

class _TodayClassesSectionState extends State<TodayClassesSection> {
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream;

  @override
  void initState() {
    super.initState();
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email != null) {
      _stream = ClassRequestService().todayClassesStream(
        teacherEmail: email,
        date: ClassRequestService.todayDateString(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.today, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              "Today's Classes",
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_stream == null)
          const _Message('Could not find your email. Please log in again.')
        else
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _stream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _Message(
                  ClassRequestService.errorMessage(snapshot.error!),
                );
              }
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final docs = snapshot.data!.docs.toList();
              if (docs.isEmpty) {
                return const _Message('No classes scheduled for today.');
              }

              // Start time অনুযায়ী সাজাই (HH:mm, তাই string তুলনাই ঠিক)
              docs.sort((a, b) {
                final aStart = (a.data()['startTime'] ?? '') as String;
                final bStart = (b.data()['startTime'] ?? '') as String;
                return aStart.compareTo(bStart);
              });

              return Column(
                children: [
                  for (final doc in docs) _ClassCard(data: doc.data()),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _ClassCard extends StatelessWidget {
  final Map<String, dynamic> data;

  const _ClassCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    String field(String key) => (data[key] ?? '') as String;

    // কোনো field না থাকলে "-" দেখাই
    String show(String key) => field(key).isEmpty ? '-' : field(key);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              show('courseName'),
              style:
                  textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Date: ${show('classDate')}'),
            const SizedBox(height: 4),
            Text('Time: ${show('startTime')} – ${show('endTime')}'),
            const SizedBox(height: 4),
            Text('Building: ${show('buildingName')}'),
            const SizedBox(height: 4),
            Text('Room: ${show('roomNumber')}'),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}