import 'package:flutter/material.dart';

import '../services/class_request_service.dart';

class CreateClassRequestScreen extends StatefulWidget {
  /// My Courses-এর card থেকে এই তিনটি আসে।
  final String courseId;
  final String courseName;
  final String teacherEmail;

  const CreateClassRequestScreen({
    super.key,
    required this.courseId,
    required this.courseName,
    required this.teacherEmail,
  });

  @override
  State<CreateClassRequestScreen> createState() =>
      _CreateClassRequestScreenState();
}

class _CreateClassRequestScreenState extends State<CreateClassRequestScreen> {
  final _formKey = GlobalKey<FormState>();

  final _courseController = TextEditingController();
  final _teacherEmailController = TextEditingController();
  final _buildingController = TextEditingController();
  final _roomController = TextEditingController();
  final _noteController = TextEditingController();

  // Picker-এর বেছে নেওয়া মান
  DateTime? _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  // Picker field-এ যে লেখা দেখা যাবে
  final _dateController = TextEditingController();
  final _startController = TextEditingController();
  final _endController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _courseController.text = widget.courseName;
    _teacherEmailController.text = widget.teacherEmail;
  }

  @override
  void dispose() {
    _courseController.dispose();
    _teacherEmailController.dispose();
    _buildingController.dispose();
    _roomController.dispose();
    _noteController.dispose();
    _dateController.dispose();
    _startController.dispose();
    _endController.dispose();
    super.dispose();
  }

  // ---------- সাহায্যকারী ফাংশন ----------

  String _two(int n) => n.toString().padLeft(2, '0');

  /// Firestore-এ সেভের জন্য: 2026-12-15
  String _formatDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

  /// Firestore-এ সেভের জন্য: 09:30 (24 ঘণ্টা)
  String _formatTime(TimeOfDay t) => '${_two(t.hour)}:${_two(t.minute)}';

  int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  // ---------- Picker ----------

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = _formatDate(picked);
      });
    }
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
    );
    if (picked != null && mounted) {
      setState(() {
        _startTime = picked;
        _startController.text = picked.format(context);
      });
    }
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime ?? _startTime ?? TimeOfDay.now(),
    );
    if (picked != null && mounted) {
      setState(() {
        _endTime = picked;
        _endController.text = picked.format(context);
      });
    }
  }

  // ---------- Submit ----------

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await ClassRequestService().createRequest(
        courseId: widget.courseId,
        courseName: _courseController.text.trim(),
        // email ছোট হাতের অক্ষরে সেভ করি, পরে মেলানো সহজ হবে
        teacherEmail: _teacherEmailController.text.trim().toLowerCase(),
        buildingName: _buildingController.text.trim(),
        roomNumber: _roomController.text.trim(),
        classDate: _formatDate(_selectedDate!),
        startTime: _formatTime(_startTime!),
        endTime: _formatTime(_endTime!),
        note: _noteController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Class request submitted successfully!'),
        ),
      );
      Navigator.of(context).pop();
      return;
    } catch (e) {
      _errorMessage = ClassRequestService.errorMessage(e);
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Create Class Request')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Course Name: course থেকে আসে, বদলানো যায় না
                    TextFormField(
                      controller: _courseController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Course Name',
                        prefixIcon: Icon(Icons.menu_book_outlined),
                        suffixIcon: Icon(Icons.lock_outline),
                      ),
                      validator: (value) {
                        if ((value?.trim() ?? '').isEmpty) {
                          return 'Please enter the course name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    // Teacher Email: course থেকে আসে, বদলানো যায় না
                    TextFormField(
                      controller: _teacherEmailController,
                      readOnly: true,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Teacher Email',
                        prefixIcon: Icon(Icons.email_outlined),
                        suffixIcon: Icon(Icons.lock_outline),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return 'Please enter the teacher email';
                        final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                        if (!emailRegex.hasMatch(text)) {
                          return 'Please enter a valid email';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _buildingController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Building Name',
                        prefixIcon: Icon(Icons.apartment_outlined),
                      ),
                      validator: (value) {
                        if ((value?.trim() ?? '').isEmpty) {
                          return 'Please enter the building name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _roomController,
                      decoration: const InputDecoration(
                        labelText: 'Room Number',
                        prefixIcon: Icon(Icons.meeting_room_outlined),
                      ),
                      validator: (value) {
                        if ((value?.trim() ?? '').isEmpty) {
                          return 'Please enter the room number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _dateController,
                      readOnly: true,
                      onTap: _pickDate,
                      decoration: const InputDecoration(
                        labelText: 'Class Date',
                        prefixIcon: Icon(Icons.calendar_today_outlined),
                      ),
                      validator: (value) {
                        if (_selectedDate == null) {
                          return 'Please select the class date';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _startController,
                      readOnly: true,
                      onTap: _pickStartTime,
                      decoration: const InputDecoration(
                        labelText: 'Start Time',
                        prefixIcon: Icon(Icons.access_time),
                      ),
                      validator: (value) {
                        if (_startTime == null) {
                          return 'Please select the start time';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _endController,
                      readOnly: true,
                      onTap: _pickEndTime,
                      decoration: const InputDecoration(
                        labelText: 'End Time',
                        prefixIcon: Icon(Icons.access_time_filled),
                      ),
                      validator: (value) {
                        if (_endTime == null) {
                          return 'Please select the end time';
                        }
                        if (_startTime != null &&
                            _minutes(_endTime!) <= _minutes(_startTime!)) {
                          return 'End time must be after start time';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _noteController,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Additional Note (optional)',
                        alignLabelWithHint: true,
                        prefixIcon: Icon(Icons.notes_outlined),
                      ),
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
                    FilledButton(
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : const Text('Submit Request'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}