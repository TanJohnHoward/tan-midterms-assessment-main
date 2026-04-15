import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import 'database_helper.dart';
import 'firestore_service.dart';

/// Wraps FirebaseAuth with clean sign-in, register, and sign-out methods.
/// All methods throw [AuthException] on failure so the UI can show messages.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final FirestoreService _firestoreService = FirestoreService();

  /// Stream of the currently authenticated user (null when signed out).
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Returns the current user, or null if not signed in.
  User? get currentUser => _auth.currentUser;

  /// Signs in with [email] and [password].
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  /// Creates a new account with [email], [password], and optional [displayName].
  /// Saves the user data to both local SQLite and Cloud Firestore.
  Future<UserCredential> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;
      if (user != null) {
        if (displayName != null && displayName.isNotEmpty) {
          await user.updateDisplayName(displayName);
        }

        final userModel = UserModel(
          uid: user.uid,
          email: email.trim(),
          displayName: displayName ?? '',
          createdAt: DateTime.now(),
        );

        // Save to Firestore
        await _firestoreService.saveUser(userModel);

        // Save to Local DB
        await _dbHelper.insertUser(userModel);
      }

      return credential;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    } catch (e) {
      throw 'Registration failed: $e';
    }
  }

  /// Signs out the current user.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  String _mapFirebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found for that email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'An account already exists for that email.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'network-request-failed':
        return 'No internet connection. Please try again.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please try again later.';
      default:
        return e.message ?? 'An error occurred. Please try again.';
    }
  }
}
