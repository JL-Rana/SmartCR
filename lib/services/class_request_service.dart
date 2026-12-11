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

  // ---------- CR: নতুন request তৈরি (আগের মতোই) ----------

  Future<void> createRequest({
    required String courseName,
    required String teacherEmail,
    required String classDate, // যেমন: 2026-12-15
    required String startTime, // যেমন: 09:30 (24 ঘণ্টা)
    required String endTime, // যেমন: 11:00
    required String roomNumber,
    required String note,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw RequestException('You are not logged in. Please log in again.');
    }

    final userDoc = await _db.collection('users').doc(user.uid).get();
    if (!userDoc.exists) {
      throw RequestException('Your profile was not found. Please log in again.');
    }
    final crName = (userDoc.data()?['name'] ?? '') as String;

    await _db.collection('class_requests').add({
      'courseName': courseName,
      'teacherEmail': teacherEmail,
      'classDate': classDate,
      'startTime': startTime,
      'endTime': endTime,
      'roomNumber': roomNumber,
      'note': note,
      'crUid': user.uid,
      'crName': crName,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------- Teacher: request দেখা ----------

  /// এই teacher-এর email-এ assign করা সব request (live stream)।
  /// শুধু একটা where থাকায় আলাদা index তৈরি করতে হয় না।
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