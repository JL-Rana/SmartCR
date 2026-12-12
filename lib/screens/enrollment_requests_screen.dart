import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/enrollment_service.dart';
import '../widgets/status_chip.dart';

class EnrollmentRequestsScreen extends StatefulWidget {
  const EnrollmentRequestsScreen({super.key});

  @override
  State<EnrollmentRequestsScreen> createState() =>
      _EnrollmentRequestsScreenState();
}

class _EnrollmentRequestsScreenState extends State<EnrollmentRequestsScreen> {
  final _service = EnrollmentService();
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream;

  // যে request-এর update চলছে (তখন সব বাটন বন্ধ থাকে)
  String? _busyRequestId;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _stream = _service.crRequestsStream(uid);
    }
  }

  /// Approve/Reject-এর আগে confirmation চায়, তারপর status বদলায়।
  Future<void> _review({
    required String requestId,
    required String studentName,
    required bool approve,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(approve ? 'Approve request?' : 'Reject request?'),
        content: Text(
          approve
              ? '$studentName will be enrolled in this course.'
              : 'The request from $studentName will be rejected. '
                  'The student can send a new request later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(approve ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _busyRequestId = requestId);

    String message;
    try {
      if (approve) {
        await _service.approveRequest(requestId);
        message = 'Request approved.';
      } else {
        await _service.rejectRequest(requestId);
        message = 'Request rejected.';
      }
    } catch (e) {
      message = EnrollmentService.errorMessage(e);
    }

    if (!mounted) return;
    setState(() => _busyRequestId = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Enrollment Requests')),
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
                        'No enrollment requests for your courses yet.');
                  }

                  // pending আগে, তারপর নতুন request আগে
                  final now = DateTime.now().millisecondsSinceEpoch;
                  int timeOf(QueryDocumentSnapshot<Map<String, dynamic>> d) {
                    final ts = d.data()['createdAt'];
                    // সার্ভারের সময় এখনো না এলে (এইমাত্র লেখা) সবচেয়ে নতুন ধরি
                    return ts is Timestamp ? ts.millisecondsSinceEpoch : now;
                  }

                  docs.sort((a, b) {
                    final aPending = a.data()['status'] == 'pending' ? 0 : 1;
                    final bPending = b.data()['status'] == 'pending' ? 0 : 1;
                    if (aPending != bPending) return aPending - bPending;
                    return timeOf(b).compareTo(timeOf(a));
                  });

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data = doc.data();
                          final studentName =
                              (data['studentName'] ?? 'the student') as String;
                          return _RequestCard(
                            data: data,
                            disabled: _busyRequestId != null,
                            onApprove: () => _review(
                              requestId: doc.id,
                              studentName: studentName,
                              approve: true,
                            ),
                            onReject: () => _review(
                              requestId: doc.id,
                              studentName: studentName,
                              approve: false,
                            ),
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
  final bool disabled;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _RequestCard({
    required this.data,
    required this.disabled,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    String field(String key) => (data[key] ?? '') as String;

    // পুরোনো request-এ Reg. Number নাও থাকতে পারে
    final regNumber = field('studentRegistrationNumber');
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
                    field('studentName'),
                    style: textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                StatusChip(status: status),
              ],
            ),
            const SizedBox(height: 12),
            Text('Reg. Number: ${regNumber.isEmpty ? '—' : regNumber}'),
            const SizedBox(height: 4),
            Text('Department: ${field('studentDepartment')}'),
            const SizedBox(height: 4),
            Text('Season: ${field('studentSeason')}'),
            const SizedBox(height: 4),
            Text('Course: ${field('courseName')}'),
            const SizedBox(height: 4),
            Text('Course Code: ${field('courseCode')}'),

            // কেবল pending request-এ Approve/Reject
            if (status == 'pending') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: disabled ? null : onReject,
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: disabled ? null : onApprove,
                      child: const Text('Approve'),
                    ),
                  ),
                ],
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