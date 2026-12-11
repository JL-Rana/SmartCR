import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'class_request_service.dart'; // RequestException এখান থেকে নিচ্ছি

class EnrollmentService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// logged-in Student-এর profile পড়ে এবং দরকারি তথ্য আছে কি না দেখে।
  Future<Map<String, dynamic>> _myProfile() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw RequestException('You are not logged in. Please log in again.');
    }

    final doc = await _db.collection('users').doc(user.uid).get();
    final profile = doc.data();
    if (profile == null) {
      throw RequestException('Your profile was not found. Please log in again.');
    }

    if (profile['role'] != 'Student') {
      throw RequestException('Only students can enroll in courses.');
    }

    final department = (profile['department'] ?? '') as String;
    final season = (profile['season'] ?? '') as String;
    if (department.isEmpty || season.isEmpty) {
      throw RequestException(
          'Your profile has no department or season. Please complete your profile.');
    }

    return profile;
  }

  /// Student-এর নিজের department-এ, এই Course Code-এর সব course খোঁজে।
  /// অন্য department-এর course বা পুরো list কখনো আনা হয় না।
  Future<List<Map<String, dynamic>>> searchCourses(String courseCode) async {
    final code = courseCode.trim().toUpperCase();
    if (code.isEmpty) {
      throw RequestException('Please enter the course code.');
    }

    final profile = await _myProfile();
    final department = profile['department'] as String;

    // Rules filter নয়, তাই department-এর শর্ত query-তে থাকা বাধ্যতামূলক
    final snapshot = await _db
        .collection('courses')
        .where('department', isEqualTo: department)
        .where('courseCode', isEqualTo: code)
        .get();

    return snapshot.docs
        .map((doc) => {...doc.data(), 'courseId': doc.id})
        .toList();
  }

  /// এই Student এই course-এ আগে request করেছে কি না।
  /// করে থাকলে তার status ফেরত দেয়, না করলে null।
  Future<String?> _existingStatus(String courseId, String uid) async {
    final snapshot = await _db
        .collection('enrollment_requests')
        .where('studentUid', isEqualTo: uid)
        .where('courseId', isEqualTo: courseId)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    return (snapshot.docs.first.data()['status'] ?? 'pending') as String;
  }

  RequestException _alreadyRequested(String status) {
    return RequestException(
        'You have already sent an enrollment request for this course '
        '(status: $status).');
  }

  /// Enrollment request পাঠায়।
  /// Enrollment Code-এর plaintext কোথাও যায় না, শুধু তার SHA-256 hash যায়।
  /// Code সঠিক কি না সেটা Firestore Rules সার্ভারে মিলিয়ে দেখে।
  Future<void> submitRequest({
    required Map<String, dynamic> course,
    required String enrollmentCode,
  }) async {
    final profile = await _myProfile();
    final uid = _auth.currentUser!.uid;
    final courseId = course['courseId'] as String;

    // আগে থেকে request থাকলে নতুন করে পাঠানো যাবে না
    final existing = await _existingStatus(courseId, uid);
    if (existing != null) {
      throw _alreadyRequested(existing);
    }

    // শুধু trim() করা হয়েছে (CR-এর code-ও trim করে সেভ করা হয়েছিল)
    final codeHash =
        sha256.convert(utf8.encode(enrollmentCode.trim())).toString();

    // একই ID মানে একই Student + একই course = একটাই request
    final ref = _db.collection('enrollment_requests').doc('${courseId}_$uid');

    try {
      await ref.set({
        'courseId': courseId,
        'courseName': course['courseName'],
        'courseCode': course['courseCode'],
        'department': course['department'],
        'crUid': course['crUid'],
        'crName': course['crName'],
        'studentUid': uid,
        'studentName': profile['name'],
        'studentDepartment': profile['department'],
        'studentSeason': profile['season'],
        'codeHash': codeHash,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        // হয় অন্য কেউ/আগের চেষ্টায় request হয়ে গেছে, নয়তো code ভুল
        final nowExisting = await _existingStatus(courseId, uid);
        if (nowExisting != null) {
          throw _alreadyRequested(nowExisting);
        }
        throw RequestException(
            'Enrollment code is incorrect. Please check it and try again.');
      }
      rethrow;
    }
  }

  static String errorMessage(Object e) {
    if (e is RequestException) {
      return e.message;
    }
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
          return 'Permission denied. Please check the Firestore rules.';
        case 'unavailable':
          return 'No internet connection. Please try again.';
        default:
          return 'Something went wrong (${e.code}). Please try again.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}