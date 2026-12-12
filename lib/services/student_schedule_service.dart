
import 'package:cloud_firestore/cloud_firestore.dart';

import 'class_request_service.dart';

class StudentScheduleService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Teacher schedule-এর একই format-এ আজকের তারিখ নেয়।
  /// Format: yyyy-MM-dd
  static String todayDateString() {
    return ClassRequestService.todayDateString();
  }

  /// নির্দিষ্ট course-এর আজকের approved class-এর live stream।
  ///
  /// Firestore Rules অনুযায়ী Student-এর নিজের enrollment
  /// approved হতে হবে।
  Stream<QuerySnapshot<Map<String, dynamic>>> todayClassesForCourse({
    required String courseId,
    required String date,
  }) {
    return _db
        .collection('class_requests')
        .where('courseId', isEqualTo: courseId)
        .where('status', isEqualTo: 'approved')
        .where('classDate', isEqualTo: date)
        .snapshots();
  }

  /// Error অনুযায়ী user-friendly message দেয়।
  static String errorMessage(Object error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Permission denied. You can only see classes of courses '
              'where your enrollment is approved. Please check the Firestore rules.';

        case 'unavailable':
          return 'No internet connection. Please try again.';

        default:
          return 'Something went wrong (${error.code}). Please try again.';
      }
    }

    return 'Something went wrong. Please try again.';
  }
}
