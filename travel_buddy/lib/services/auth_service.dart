import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user.dart';

// Accounts use Firebase Authentication (email + password). Each account also
// has a profile document at users/{uid} in Cloud Firestore.
class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  // Emits the signed-in Firebase user, or null after logout.
  static Stream<User?> authStateChanges() => _auth.authStateChanges();

  static User? get firebaseUser => _auth.currentUser;

  static String? get currentUid => _auth.currentUser?.uid;

  // Creates the account and its users/{uid} profile.
  static Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    if (name.isEmpty) throw Exception('Please enter your name.');
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user!;
      // The display name goes into the ID token, which the API reads.
      await user.updateDisplayName(name);

      final normalisedEmail = email.trim().toLowerCase();
      await _userDoc(user.uid).set({
        'name': name,
        'email': normalisedEmail,
        'phone': phone ?? '',
        'avatarId': 0,
        'avatarUrl': '',
        'createdAt': FieldValue.serverTimestamp(),
      });

      return AppUser(
        id: user.uid,
        name: name,
        email: normalisedEmail,
        phone: phone,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(friendlyAuthError(e));
    }
  }

  static Future<void> login({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(friendlyAuthError(e));
    }
  }

  static Future<void> logout() => _auth.signOut();

  // The signed-in user's profile, or null when logged out.
  // Creates the profile document if it is missing (e.g. an account made
  // in the Firebase console).
  static Future<AppUser?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final doc = await _userDoc(user.uid).get();
    if (doc.exists) return AppUser.fromFirestore(doc);

    final email = (user.email ?? '').toLowerCase();
    final name = user.displayName?.isNotEmpty == true
        ? user.displayName!
        : email.split('@').first;
    await _userDoc(user.uid).set({
      'name': name,
      'email': email,
      'phone': '',
      'avatarId': 0,
      'avatarUrl': '',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return AppUser(id: user.uid, name: name, email: email);
  }

  // Live profile updates for the signed-in user.
  static Stream<AppUser?> currentUserStream() {
    final uid = currentUid;
    if (uid == null) return Stream.value(null);
    return _userDoc(uid).snapshots().map(
          (doc) => doc.exists ? AppUser.fromFirestore(doc) : null,
        );
  }

  // Updates name, phone and avatar in users/{uid}.
  static Future<AppUser> updateProfile({
    required String name,
    String? phone,
    int? avatarId,
    String? avatarUrl,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Please log in again.');
    if (name.isEmpty) throw Exception('Name cannot be empty.');

    await _userDoc(user.uid).update({
      'name': name,
      'phone': phone ?? '',
      'avatarId': ?avatarId,
      'avatarUrl': ?avatarUrl,
    });
    if (user.displayName != name) await user.updateDisplayName(name);

    return AppUser.fromFirestore(await _userDoc(user.uid).get());
  }

  // Firebase ID token for the Travel Buddy API.
  static Future<String> getIdToken() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Please log in again.');
    final token = await user.getIdToken();
    if (token == null) throw Exception('Please log in again.');
    return token;
  }

  static String friendlyAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists for that email. Try logging in.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'missing-password':
        return 'Please enter your password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      default:
        return e.message ?? 'Something went wrong. Please try again.';
    }
  }
}
