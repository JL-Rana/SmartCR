import 'package:flutter/material.dart';

import '../services/enrollment_service.dart';

class EnrollCourseScreen extends StatefulWidget {
  const EnrollCourseScreen({super.key});

  @override
  State<EnrollCourseScreen> createState() => _EnrollCourseScreenState();
}

class _EnrollCourseScreenState extends State<EnrollCourseScreen> {
  final _service = EnrollmentService();
  final _codeController = TextEditingController();
  final _registrationNumberController = TextEditingController();
  final _enrollmentCodeController = TextEditingController();

  List<Map<String, dynamic>>? _courses; // null = এখনো search করা হয়নি
  Map<String, dynamic>? _selected;

  bool _isSearching = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _codeController.dispose();
    _registrationNumberController.dispose();
    _enrollmentCodeController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_codeController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Please enter the course code');
      return;
    }

    setState(() {
      _isSearching = true;
      _errorMessage = null;
      _courses = null;
      _selected = null;
      _enrollmentCodeController.clear();
    });

    try {
      final result = await _service.searchCourses(_codeController.text);
      if (!mounted) return;
      setState(() => _courses = result);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = EnrollmentService.errorMessage(e));
    }

    if (mounted) {
      setState(() => _isSearching = false);
    }
  }

  Future<void> _submit() async {
    final selected = _selected;
    if (selected == null) return;

    // শুরু ও শেষের ফাঁকা জায়গা বাদ দিয়ে দেখি
    if (_registrationNumberController.text.trim().isEmpty) {
      setState(() =>
          _errorMessage = 'Please enter your university registration number');
      return;
    }
    if (_enrollmentCodeController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Please enter the enrollment code');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      // নিজের course হলে 'approved', অন্যের course হলে 'pending'
      final status = await _service.submitRequest(
        course: selected,
        enrollmentCode: _enrollmentCodeController.text,
        registrationNumber: _registrationNumberController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'approved'
                ? 'You are enrolled in this course.'
                : 'Enrollment request sent. Waiting for CR approval.',
          ),
        ),
      );
      Navigator.of(context).pop();
      return;
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = EnrollmentService.errorMessage(e));
      }
    }

    if (mounted) {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final courses = _courses;
    final selected = _selected;

    return Scaffold(
      appBar: AppBar(title: const Text('Enroll in Course')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ধাপ ১: Course Code
                  TextField(
                    controller: _codeController,
                    textCapitalization: TextCapitalization.characters,
                    enabled: !_isSubmitting,
                    decoration: const InputDecoration(
                      labelText: 'Course Code (e.g. CSE-101)',
                      prefixIcon: Icon(Icons.tag),
                    ),
                    onSubmitted: (_) => _search(),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: (_isSearching || _isSubmitting) ? null : _search,
                    child: _isSearching
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : const Text('Search Course'),
                  ),
                  const SizedBox(height: 16),

                  // ধাপ ২: ফলাফল
                  if (courses != null && courses.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Text(
                        'No course found. Please check the course code.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  if (courses != null && courses.isNotEmpty) ...[
                    Text(
                      courses.length == 1
                          ? 'Course found. Tap to select:'
                          : '${courses.length} courses found. Tap one to select:',
                    ),
                    const SizedBox(height: 8),
                    for (final course in courses)
                      Card(
                        color: identical(course, selected)
                            ? colors.primaryContainer
                            : null,
                        child: ListTile(
                          title: Text('${course['courseName']}'),
                          subtitle: Text(
                            'Code: ${course['courseCode']}\n'
                            'CR: ${course['crName']}',
                          ),
                          isThreeLine: true,
                          trailing: identical(course, selected)
                              ? Icon(Icons.check_circle, color: colors.primary)
                              : null,
                          onTap: _isSubmitting
                              ? null
                              : () {
                                  setState(() {
                                    _selected = course;
                                    _errorMessage = null;
                                    _enrollmentCodeController.clear();
                                  });
                                },
                        ),
                      ),
                    const SizedBox(height: 16),
                  ],

                  // ধাপ ৩: Registration Number ও Enrollment Code (course বাছার পর)
                  if (selected != null) ...[
                    TextField(
                      controller: _registrationNumberController,
                      enabled: !_isSubmitting,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'University Registration Number',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _enrollmentCodeController,
                      enabled: !_isSubmitting,
                      decoration: const InputDecoration(
                        labelText: 'Enrollment Code',
                        helperText: 'Ask your CR for this code.',
                        prefixIcon: Icon(Icons.vpn_key_outlined),
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.error),
                      ),
                    ),

                  if (selected != null)
                    FilledButton(
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : const Text('Submit Enrollment Request'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}