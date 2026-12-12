import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/enrollment_service.dart';
import '../services/student_schedule_service.dart';

/// Student Dashboard-এর "Today's Classes" section।
///
/// কাজের ধারা:
/// 1. Student-এর নিজের enrollment request শোনে (UID দিয়ে)।
/// 2. যেগুলো `approved`, প্রতিটির জন্য আলাদা করে সেই course-এর আজকের
///    approved class শোনে (একটা course = একটা subscription)।
/// 3. সবগুলোর ফল জোড়া লাগিয়ে startTime অনুযায়ী সাজিয়ে দেখায়।
/// Course Code আসে Student-এর নিজের approved enrollment থেকে,
/// কারণ `class_requests` document-এ courseCode নেই।
class StudentTodayClassesSection extends StatefulWidget {
  const StudentTodayClassesSection({super.key});

  @override
  State<StudentTodayClassesSection> createState() =>
      _StudentTodayClassesSectionState();
}

class _StudentTodayClassesSectionState
    extends State<StudentTodayClassesSection> {
  final _scheduleService = StudentScheduleService();
  final String _today = StudentScheduleService.todayDateString();

  // enrollment তালিকার subscription
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _enrollmentSub;

  // প্রতিটি approved course-এর class subscription (courseId -> subscription)
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
      _classSubs = {};

  // approved course-এর তথ্য: courseId -> {courseName, courseCode}
  Map<String, Map<String, String>> _approvedCourses = {};

  // প্রতিটি course-এর আজকের class: courseId -> class-এর data-র তালিকা
  // (key থাকা মানে সেই course-এর প্রথম ফল এসে গেছে, তালিকা খালিও হতে পারে)
  final Map<String, List<Map<String, dynamic>>> _classesByCourse = {};

  bool _enrollmentsLoaded = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _errorMessage = 'You are not logged in. Please log in again.';
      return;
    }

    _enrollmentSub = EnrollmentService()
        .studentRequestsStream(uid)
        .listen(_onEnrollments, onError: _onError);
  }

  @override
  void dispose() {
    _enrollmentSub?.cancel();
    for (final sub in _classSubs.values) {
      sub.cancel();
    }
    _classSubs.clear();
    super.dispose();
  }

  void _onError(Object error) {
    if (!mounted) return;
    setState(() => _errorMessage = StudentScheduleService.errorMessage(error));
  }

  /// Enrollment তালিকা বদলালে: নতুন approved course-এর subscription যোগ করি,
  /// আর যে course আর approved নেই তার subscription বাতিল করি।
  void _onEnrollments(QuerySnapshot<Map<String, dynamic>> snapshot) {
    if (!mounted) return;

    // এখন যেগুলো approved
    final approved = <String, Map<String, String>>{};
    for (final doc in snapshot.docs) {
      final data = doc.data();
      if (data['status'] != 'approved') continue;

      final courseId = (data['courseId'] ?? '') as String;
      if (courseId.isEmpty) continue;

      approved[courseId] = {
        'courseName': (data['courseName'] ?? '') as String,
        'courseCode': (data['courseCode'] ?? '') as String,
      };
    }

    // আর approved নেই এমন course: subscription ও জমানো class মুছি
    for (final courseId in _classSubs.keys.toList()) {
      if (!approved.containsKey(courseId)) {
        _classSubs.remove(courseId)?.cancel();
        _classesByCourse.remove(courseId);
      }
    }

    // নতুন approved course: subscription যোগ করি
    // (আগে থেকেই থাকলে আবার নতুন করে শুনি না)
    for (final courseId in approved.keys) {
      if (_classSubs.containsKey(courseId)) continue;

      _classSubs[courseId] = _scheduleService
          .todayClassesForCourse(courseId: courseId, date: _today)
          .listen(
        (classSnapshot) {
          if (!mounted) return;
          setState(() {
            _classesByCourse[courseId] =
                classSnapshot.docs.map((d) => d.data()).toList();
          });
        },
        onError: _onError,
      );
    }

    setState(() {
      _approvedCourses = approved;
      _enrollmentsLoaded = true;
    });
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
        _buildBody(),
      ],
    );
  }

  Widget _buildBody() {
    if (_errorMessage != null) {
      return _Message(_errorMessage!);
    }

    // Enrollment তালিকা না আসা পর্যন্ত, অথবা কোনো approved course-এর
    // class এখনো না আসা পর্যন্ত loading
    final stillLoading = !_enrollmentsLoaded ||
        _approvedCourses.keys.any((id) => !_classesByCourse.containsKey(id));
    if (stillLoading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    // সব course-এর class একসঙ্গে করি; Course Code enrollment থেকে বসাই
    final classes = <Map<String, dynamic>>[];
    _approvedCourses.forEach((courseId, course) {
      final list = _classesByCourse[courseId] ?? const <Map<String, dynamic>>[];
      for (final data in list) {
        classes.add({
          ...data,
          'courseName': data['courseName'] ?? course['courseName'],
          'courseCode': course['courseCode'],
        });
      }
    });

    if (classes.isEmpty) {
      return const _Message('No classes scheduled for today.');
    }

    // Start time অনুযায়ী সাজাই (HH:mm, তাই string তুলনাই ঠিক)
    classes.sort((a, b) {
      final aStart = (a['startTime'] ?? '') as String;
      final bStart = (b['startTime'] ?? '') as String;
      return aStart.compareTo(bStart);
    });

    return Column(
      children: [
        for (final data in classes) _ClassCard(data: data),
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
            Text('Code: ${show('courseCode')}'),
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