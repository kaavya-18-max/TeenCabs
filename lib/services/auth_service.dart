import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Stream of authentication state changes
  Stream<User?> get userStream => _auth.authStateChanges();

  // Current authenticated user
  User? get currentUser => _auth.currentUser;

  // ── SIGN UP ───────────────────────────────────────────────
  // Creates Firebase Auth user account and initializes the Firestore
  // documents: users/{uid} and user_profiles/{uid}.
  Future<UserCredential?> signUp({
    required String email,
    required String password,
    required String displayName,
    String role = 'teen',
    String? phone,
    String? guardianId,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;
      if (user == null) return null;

      // Update display name in Firebase Auth
      await user.updateDisplayName(displayName.trim());

      // Create corresponding Firestore documents
      await _createFirestoreDocs(
        uid: user.uid,
        email: email.trim(),
        displayName: displayName.trim(),
        role: role,
        phone: phone?.trim(),
        guardianId: role == 'teen' ? (guardianId ?? 'mock_parent_user') : null,
      );

      return credential;
    } on FirebaseAuthException catch (e) {
      throw _authError(e);
    } catch (e) {
      debugPrint("SignUp general exception: $e");
      rethrow;
    }
  }

  // ── LOG IN ────────────────────────────────────────────────
  // Signs in an existing user with email and password
  Future<UserCredential?> logIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;
      if (user != null) {
        // Ensure user document exists in Firestore (handles legacy accounts)
        await ensureUserDocExists(user: user);
      }

      return credential;
    } on FirebaseAuthException catch (e) {
      throw _authError(e);
    } catch (e) {
      debugPrint("LogIn general exception: $e");
      rethrow;
    }
  }

  // ── PASSWORD RESET ────────────────────────────────────────
  // Sends a password reset link to the given email
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _authError(e);
    }
  }

  // ── SIGN OUT ──────────────────────────────────────────────
  // Signs out the current user session
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint("Error signing out: $e");
    }
  }

  // ── FETCH USER ROLE & PROFILE ─────────────────────────────
  Future<Map<String, dynamic>?> getUserData(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        return doc.data();
      }
    } catch (e) {
      debugPrint("Error fetching user data: $e");
    }
    return null;
  }

  // ── ENSURE FIRESTORE DOCS EXIST ───────────────────────────
  Future<void> ensureUserDocExists({
    required User user,
    String defaultRole = 'teen',
  }) async {
    try {
      final userDocRef = _db.collection('users').doc(user.uid);
      final docSnap = await userDocRef.get();
      if (!docSnap.exists) {
        await _createFirestoreDocs(
          uid: user.uid,
          email: user.email ?? '',
          displayName: user.displayName ?? 'Rider',
          role: defaultRole,
        );
      }
    } catch (e) {
      debugPrint("Error ensuring Firestore doc exists: $e");
    }
  }

  // ── CREATE FIRESTORE DOCS ─────────────────────────────────
  Future<void> _createFirestoreDocs({
    required String uid,
    required String email,
    required String displayName,
    required String role,
    String? phone,
    String? guardianId,
  }) async {
    final batch = _db.batch();

    // 1. users/{uid}
    final userMap = <String, dynamic>{
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'role': role,
      'phone': phone ?? '',
      'onboardingCompleted': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (role == 'teen' && guardianId != null) {
      userMap['guardianId'] = guardianId;
    }

    batch.set(_db.collection('users').doc(uid), userMap, SetOptions(merge: true));

    // 2. user_profiles/{uid} (for teens)
    if (role == 'teen') {
      batch.set(
        _db.collection('user_profiles').doc(uid),
        {
          'userId': uid,
          'categoryScores': {},
          'completedCategories': [],
          'onboardingCompleted': false,
          'lastUpdatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();
  }

  // ── ERROR HANDLER ─────────────────────────────────────────
  String _authError(FirebaseAuthException e) {
    debugPrint("FirebaseAuthException: code=${e.code}, message=${e.message}");
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account with this email address already exists. Please sign in instead.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password must be at least 6 characters in length.';
      case 'user-not-found':
      case 'invalid-credential':
        return 'Invalid email or password. Please verify your credentials and try again.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'user-disabled':
        return 'This account has been temporarily disabled. Please contact support.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network connection error. Please verify your internet connection.';
      default:
        return e.message ?? 'An unexpected authentication error occurred. Please try again.';
    }
  }
}
