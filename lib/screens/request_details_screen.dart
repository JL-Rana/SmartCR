import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/class_request_service.dart';
import '../widgets/status_chip.dart';

class RequestDetailsScreen extends StatefulWidget {
  final String requestId;

  const RequestDetailsScreen({super.key, required this.requestId});

  @override
  State<RequestDetailsScreen> createState() => _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends State<RequestDetailsScreen> {
  final _service = ClassRequestService();
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _stream;

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _stream = _service.requestStream(widget.requestId);
  }

  /// confirmation dialog দেখিয়ে Approve বা Reject করে।
  Future<void> _review(String newStatus) async {
    final isApprove = newStatus == 'approved';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isApprove ? 'Approve request?' : 'Reject request?'),
        content: Text(
          'Are you sure you want to ${isApprove ? 'approve' : 'reject'} '
          'this class request? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(isApprove ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await _service.updateStatus(
        requestId: widget.requestId,
        newStatus: newStatus,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isApprove
                  ? 'Request approved successfully.'
                  : 'Request rejected successfully.',
            ),
          ),
        );
      }
    } catch (e) {
      _errorMessage = ClassRequestService.errorMessage(e);
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request Details')),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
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
            if (!snapshot.data!.exists) {
              return const _CenterMessage('This request no longer exists.');
            }

            final data = snapshot.data!.data()!;
            String field(String key) => (data[key] ?? '') as String;

            // পুরনো request-এ নতুন field না থাকলে "-" দেখাই
            String show(String key) => field(key).isEmpty ? '-' : field(key);

            final status = field('status');
            final note = field('note');
            final colors = Theme.of(context).colorScheme;

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Card(
                    elevation: 0,
                    color: colors.surfaceContainerHighest,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  field('courseName'),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                              StatusChip(status: status),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _InfoRow(label: 'CR Name', value: show('crName')),
                          _InfoRow(label: 'Department', value: show('department')),
                          _InfoRow(label: 'Season', value: show('season')),
                          _InfoRow(
                              label: 'Teacher Email',
                              value: show('teacherEmail')),
                          _InfoRow(
                              label: 'Building Name',
                              value: show('buildingName')),
                          _InfoRow(label: 'Room Number', value: show('roomNumber')),
                          _InfoRow(label: 'Class Date', value: show('classDate')),
                          _InfoRow(label: 'Start Time', value: show('startTime')),
                          _InfoRow(label: 'End Time', value: show('endTime')),
                          _InfoRow(
                            label: 'Note',
                            value: note.isEmpty ? 'No note provided' : note,
                          ),
                          const SizedBox(height: 16),

                          if (_errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: colors.error),
                              ),
                            ),

                          if (status == 'pending') ...[
                            if (_isLoading)
                              const Center(child: CircularProgressIndicator())
                            else ...[
                              FilledButton.icon(
                                onPressed: () => _review('approved'),
                                icon: const Icon(Icons.check_circle_outline),
                                label: const Text('Approve'),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () => _review('rejected'),
                                icon: const Icon(Icons.cancel_outlined),
                                label: const Text('Reject'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(52),
                                  foregroundColor: colors.error,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ],
                          ] else
                            Text(
                              'This request has already been $status.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
          ),
          const SizedBox(height: 2),
          Text(value, style: Theme.of(context).textTheme.bodyLarge),
        ],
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