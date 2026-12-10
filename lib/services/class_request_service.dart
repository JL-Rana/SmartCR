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

  /// নতুন class request তৈরি করে `class_requests` collection-এ সেভ করে।
  Future<void> createRequest({
    required String courseName,
    required String teacherEmail,
    required String classDate, // যেমন: 2026-12-15
    required String startTime, // যেমন: 09:30 (24 ঘণ্টা)
    required String endTime, // যেমন: 11:00
    required String roomNumber,
    required String note,
  }) async {
    // ১. বর্তমান user-এর UID
    final user = _auth.currentUser;
    if (user == null) {
      throw RequestException('You are not logged in. Please log in again.');
    }

    // ২. users collection থেকে CR-এর নাম
    final userDoc = await _db.collection('users').doc(user.uid).get();
    if (!userDoc.exists) {
      throw RequestException('Your profile was not found. Please log in again.');
    }
    final crName = (userDoc.data()?['name'] ?? '') as String;

    // ৩. request সেভ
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

  /// যেকোনো error থেকে ব্যবহারকারীর বোধগম্য বার্তা তৈরি করে।
  static String errorMessage(Object e) {
    if (e is RequestException) {
      return e.message;
    }
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
          return 'You do not have permission to create a request. '
              'Please check the Firestore rules.';
        case 'unavailable':
          return 'No internet connection. Please try again.';
        default:
          return 'Could not submit the request (${e.code}). Please try again.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}