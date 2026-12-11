import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'class_request_service.dart'; // RequestException এখান থেকে নিচ্ছি

class CourseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// নতুন course তৈরি করে।
  /// - public তথ্য যায় `courses/{courseId}`-এ
  /// - Enrollment Code যায় আলাদা `course_enrollment_secrets/{courseId}`-এ
  /// দুটো একই batch-এ লেখা হয়: হয় দুটোই সেভ হবে, নয়তো কোনোটাই না।
  Future<void> createCourse({
    required String courseName,
    required String courseCode,
    required String teacherEmail,
    required String enrollmentCode,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw RequestException('You are not logged in. Please log in again.');
    }

    // CR-এর নাম ও Department profile থেকে নিই
    final userDoc = await _db.collection('users').doc(user.uid).get();
    final profile = userDoc.data();
    if (profile == null) {
      throw RequestException('Your profile was not found. Please log in again.');
    }
    final crName = (profile['name'] ?? '') as String;
    final department = (profile['department'] ?? '') as String;
    if (department.isEmpty) {
      throw RequestException(
          'Your profile has no department. Please log out and log in again.');
    }

    // নতুন document-এর ID আগে থেকেই পাই, যাতে secret-এ একই ID ব্যবহার করা যায়
    final courseRef = _db.collection('courses').doc();
    final secretRef =
        _db.collection('course_enrollment_secrets').doc(courseRef.id);

    final batch = _db.batch();

    // public তথ্য (এখানে Enrollment Code নেই)
    batch.set(courseRef, {
      'courseId': courseRef.id,
      'courseName': courseName.trim(),
      'courseCode': courseCode.trim().toUpperCase(),
      'teacherEmail': teacherEmail.trim().toLowerCase(),
      'department': department,
      'crUid': user.uid,
      'crName': crName,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // private তথ্য
    batch.set(secretRef, {
      'enrollmentCode': enrollmentCode.trim(),
      'courseId': courseRef.id,
      'crUid': user.uid,
    });

    await batch.commit();
  }

  /// এই CR-এর তৈরি সব course (live stream)।
  /// শুধু একটা where থাকায় আলাদা index লাগে না।
  Stream<QuerySnapshot<Map<String, dynamic>>> myCoursesStream(String crUid) {
    return _db
        .collection('courses')
        .where('crUid', isEqualTo: crUid)
        .snapshots();
  }

  static String errorMessage(Object e) {
    if (e is RequestException) {
      return e.message;
    }
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
          return 'Permission denied. Only a CR can create or view courses. '
              'Please check the Firestore rules.';
        case 'unavailable':
          return 'No internet connection. Please try again.';
        default:
          return 'Something went wrong (${e.code}). Please try again.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}