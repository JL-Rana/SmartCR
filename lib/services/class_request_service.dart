import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// আমাদের নিজস্ব সহজ error, যার বার্তা সরাসরি ব্যবহারকারীকে দেখানো যায়।
class RequestException implements Exception {
  final String message;
  RequestException(this.message);
}

class ClassRequestService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ---------- CR: নতুন request তৈরি ----------

  /// CR-এর নাম, Department ও Season `users/{uid}` profile থেকে নিয়ে
  /// request-এর সাথে সেভ করে।
  Future<void> createRequest({
    required String courseId,
    required String courseName,
    required String teacherEmail,
    required String buildingName,
    required String roomNumber,
    required String classDate, // যেমন: 2026-12-15
    required String startTime, // যেমন: 09:30 (24 ঘণ্টা)
    required String endTime, // যেমন: 11:00
    required String note,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw RequestException('You are not logged in. Please log in again.');
    }

    // CR-এর profile
    final userDoc = await _db.collection('users').doc(user.uid).get();
    final profile = userDoc.data();
    if (profile == null) {
      throw RequestException('Your profile was not found. Please log in again.');
    }
    final crName = (profile['name'] ?? '') as String;
    final department = (profile['department'] ?? '') as String;
    final season = (profile['season'] ?? '') as String;
    if (department.isEmpty || season.isEmpty) {
      throw RequestException(
          'Your profile has no department or season. Please log out and log in again.');
    }

    await _db.collection('class_requests').add({
      'courseId': courseId,
      'courseName': courseName,
      'teacherEmail': teacherEmail,
      'department': department,
      'season': season,
      'buildingName': buildingName,
      'roomNumber': roomNumber,
      'classDate': classDate,
      'startTime': startTime,
      'endTime': endTime,
      'note': note,
      'crUid': user.uid,
      'crName': crName,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------- CR: একটা course-এর request history ----------

  /// নির্দিষ্ট course-এ এই CR-এর করা সব request (live stream)।
  /// `crUid` শর্তটা Firestore rules-এর সাথে মেলার জন্য জরুরি।
  /// দুটোই `==` শর্ত, তাই আলাদা composite index লাগে না।
  Stream<QuerySnapshot<Map<String, dynamic>>> courseRequestsStream({
    required String courseId,
    required String crUid,
  }) {
    return _db
        .collection('class_requests')
        .where('courseId', isEqualTo: courseId)
        .where('crUid', isEqualTo: crUid)
        .snapshots();
  }

  // ---------- Teacher: request দেখা ----------

  /// এই teacher-এর email-এ assign করা সব request (live stream)।
  Stream<QuerySnapshot<Map<String, dynamic>>> teacherRequestsStream(
      String teacherEmail) {
    return _db
        .collection('class_requests')
        .where('teacherEmail', isEqualTo: teacherEmail.toLowerCase())
        .snapshots();
  }

  /// একটা নির্দিষ্ট request-এর live stream (details screen-এর জন্য)।
  Stream<DocumentSnapshot<Map<String, dynamic>>> requestStream(
      String requestId) {
    return _db.collection('class_requests').doc(requestId).snapshots();
  }

  // ---------- Teacher: আজকের ক্লাস ----------

  /// আজকের তারিখ, ঠিক সেই ফরম্যাটে যেভাবে `classDate` সেভ হয়:
  /// "yyyy-MM-dd" (ফোনের স্থানীয় সময়, মাস ও দিন দুই অঙ্কে), যেমন 2026-12-11।
  /// এটা create_class_request_screen.dart-এর `_formatDate`-এর সাথে মেলে।
  static String todayDateString() {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${now.year}-${two(now.month)}-${two(now.day)}';
  }

  /// এই teacher-এর approved ক্লাস, যার তারিখ [date] (live stream)।
  /// তিনটিই `==` শর্ত, কোনো orderBy নেই, তাই composite index লাগে না।
  /// Start time অনুযায়ী সাজানো screen-এ হয়।
  Stream<QuerySnapshot<Map<String, dynamic>>> todayClassesStream({
    required String teacherEmail,
    required String date,
  }) {
    return _db
        .collection('class_requests')
        .where('teacherEmail', isEqualTo: teacherEmail.toLowerCase())
        .where('status', isEqualTo: 'approved')
        .where('classDate', isEqualTo: date)
        .snapshots();
  }

  // ---------- Teacher: Approve / Reject ----------

  /// [newStatus] হতে হবে 'approved' অথবা 'rejected'।
  /// pending ছাড়া অন্য অবস্থায় থাকলে Firestore rules update আটকে দেবে।
  Future<void> updateStatus({
    required String requestId,
    required String newStatus,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw RequestException('You are not logged in. Please log in again.');
    }
    if (newStatus != 'approved' && newStatus != 'rejected') {
      throw RequestException('Invalid status.');
    }

    await _db.collection('class_requests').doc(requestId).update({
      'status': newStatus,
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedBy': user.uid,
    });
  }

  // ---------- Error বার্তা ----------

  static String errorMessage(Object e) {
    if (e is RequestException) {
      return e.message;
    }
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
          return 'Permission denied. The request may already be reviewed, '
              'or you are not allowed to do this action.';
        case 'unavailable':
          return 'No internet connection. Please try again.';
        case 'not-found':
          return 'This request no longer exists.';
        default:
          return 'Something went wrong (${e.code}). Please try again.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}