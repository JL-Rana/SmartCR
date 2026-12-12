import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'class_request_service.dart'; // RequestException এখান থেকে নিচ্ছি

class EnrollmentService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // =====================================================================
  // Student: course খোঁজা ও enrollment request পাঠানো
  // =====================================================================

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

  /// pending বা approved অবস্থায় থাকলে নতুন request পাঠানো যায় না।
  RequestException _alreadyRequested(String status) {
    if (status == 'approved') {
      return RequestException(
          'Your enrollment request for this course is already approved.');
    }
    return RequestException(
        'You have already sent an enrollment request for this course. '
        'It is waiting for the CR to review it.');
  }

  /// Enrollment request পাঠায় (নতুন request, অথবা rejected request আবার পাঠানো)।
  ///
  /// - [registrationNumber] University Registration Number; খালি রাখা যায় না,
  ///   শুরু-শেষের ফাঁকা জায়গা trim করে `studentRegistrationNumber` হিসেবে সেভ হয়।
  ///   Rejected request আবার পাঠানোর সময়ও নতুন করে দিতে হয়।
  /// - Enrollment Code-এর plaintext কোথাও যায় না, শুধু SHA-256 hash যায়।
  /// - Code সঠিক কি না সেটা Firestore Rules সার্ভারে মিলিয়ে দেখে।
  /// - Document ID সবসময় `{courseId}_{studentUid}`, তাই duplicate হয় না।
  /// - Request আগে `rejected` থাকলে একই `set()` call document-টা পুরো নতুন করে
  ///   লেখে: status আবার `pending`, `createdAt` নতুন, আর পুরোনো
  ///   `reviewedAt` ও `reviewedBy` আপনাআপনি মুছে যায় (নতুন data-তে সেগুলো নেই)।
  /// - `pending` বা `approved` থাকলে পাঠানো যায় না।
  Future<void> submitRequest({
    required Map<String, dynamic> course,
    required String enrollmentCode,
    required String registrationNumber,
  }) async {
    final regNumber = registrationNumber.trim();
    if (regNumber.isEmpty) {
      throw RequestException('Please enter your university registration number.');
    }

    final profile = await _myProfile();
    final uid = _auth.currentUser!.uid;
    final courseId = course['courseId'] as String;

    // pending/approved হলে থামো; rejected হলে আবার পাঠাতে দাও
    final existing = await _existingStatus(courseId, uid);
    if (existing != null && existing != 'rejected') {
      throw _alreadyRequested(existing);
    }

    // শুধু trim() করা হয়েছে (CR-এর code-ও trim করে সেভ করা হয়েছিল)
    final codeHash =
        sha256.convert(utf8.encode(enrollmentCode.trim())).toString();

    // একই ID মানে একই Student + একই course = একটাই request
    final ref = _db.collection('enrollment_requests').doc('${courseId}_$uid');

    try {
      // merge ছাড়া set(): নতুন হলে create, rejected থাকলে পুরো document বদলে
      // যায় (Rules দুই ক্ষেত্রেই Enrollment Code-এর hash আবার যাচাই করে)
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
        'studentRegistrationNumber': regNumber,
        'codeHash': codeHash,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        // হয় অন্য কোনো চেষ্টায় request pending/approved হয়ে গেছে, নয়তো code ভুল
        final nowExisting = await _existingStatus(courseId, uid);
        if (nowExisting != null && nowExisting != 'rejected') {
          throw _alreadyRequested(nowExisting);
        }
        throw RequestException(
            'Enrollment code is incorrect. Please check it and try again.');
      }
      rethrow;
    }
  }

  // =====================================================================
  // Student: নিজের request ও enrolled course দেখা
  // =====================================================================

  /// এই Student-এর নিজের সব enrollment request (live stream)।
  /// `studentUid` শর্তটা Firestore rules-এর সাথে মেলার জন্য জরুরি।
  /// একটাই `==` শর্ত, তাই আলাদা index লাগে না।
  /// Approved হলে enrolled, pending/rejected হলে শুধু status দেখানো screen-এর কাজ।
  Stream<QuerySnapshot<Map<String, dynamic>>> studentRequestsStream(
      String studentUid) {
    return _db
        .collection('enrollment_requests')
        .where('studentUid', isEqualTo: studentUid)
        .snapshots();
  }

  // =====================================================================
  // CR: নিজের course-এর request দেখা ও approve/reject করা
  // =====================================================================

  /// এই CR-এর নিজের course-এর সব enrollment request (live stream)।
  /// `crUid` শর্তটা Firestore rules-এর সাথে মেলার জন্য জরুরি।
  /// একটাই `==` শর্ত, তাই আলাদা index লাগে না।
  Stream<QuerySnapshot<Map<String, dynamic>>> crRequestsStream(String crUid) {
    return _db
        .collection('enrollment_requests')
        .where('crUid', isEqualTo: crUid)
        .snapshots();
  }

  Future<void> approveRequest(String requestId) {
    return _review(requestId, 'approved');
  }

  Future<void> rejectRequest(String requestId) {
    return _review(requestId, 'rejected');
  }

  /// শুধু `status`, `reviewedAt`, `reviewedBy` বদলায়।
  /// Request `pending` না থাকলে, বা CR এর মালিক না হলে Firestore rules আটকে দেবে।
  Future<void> _review(String requestId, String newStatus) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw RequestException('You are not logged in. Please log in again.');
    }
    if (newStatus != 'approved' && newStatus != 'rejected') {
      throw RequestException('Invalid status.');
    }

    try {
      await _db.collection('enrollment_requests').doc(requestId).update({
        'status': newStatus,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': user.uid,
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw RequestException(
            'This request was already reviewed, or you are not allowed to '
            'review it.');
      }
      rethrow;
    }
  }

  // =====================================================================
  // Error বার্তা
  // =====================================================================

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
        case 'not-found':
          return 'This request no longer exists.';
        default:
          return 'Something went wrong (${e.code}). Please try again.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}