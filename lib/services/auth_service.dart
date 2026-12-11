import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// নতুন account তৈরি করে এবং users collection-এ তথ্য সেভ করে।
  /// CR ও Student-এর জন্য [department] ও [season] দিতে হয়।
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String? department,
    String? season,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user!;

    try {
      await _db.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': name,
        'email': email,
        'role': role,
        // null হলে field-টি document-এ যাবে না
        'department': ?department,
        'season': ?season,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Firestore-এ সেভ না হলে অর্ধেক-তৈরি account মুছে ফেলি
      await user.delete();
      rethrow;
    }
  }

  /// পুরনো account-এর profile-এ Department ও Season যোগ করে (একবারই)।
  Future<void> completeProfile({
    required String department,
    required String season,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Not logged in');
    }
    await _db.collection('users').doc(user.uid).update({
      'department': department,
      'season': season,
    });
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  /// FirebaseAuthException-কে ব্যবহারকারীর বোধগম্য বার্তায় রূপান্তর করে।
  static String errorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered. Please log in.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      default:
        return 'Authentication failed (${e.code}). Please try again.';
    }
  }

  /// Profile সেভের error-কে সহজ বার্তায় রূপান্তর করে।
  static String profileErrorMessage(Object e) {
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
          return 'Permission denied. Your profile may already be completed.';
        case 'unavailable':
          return 'No internet connection. Please try again.';
        default:
          return 'Could not save your profile (${e.code}). Please try again.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}