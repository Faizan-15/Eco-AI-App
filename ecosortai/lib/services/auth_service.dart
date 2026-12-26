import 'package:firebase_auth/firebase_auth.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  FirebaseAuth get _auth => FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  static String? validateName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.length < 2) {
      return 'Enter your full name (at least 2 characters).';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final normalized = (value ?? '').trim().toLowerCase();
    if (normalized.isEmpty) return 'Enter your email address.';
    if (!_emailRegex.hasMatch(normalized)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    final raw = value ?? '';
    if (raw.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  static String displayFirstName(User? user) {
    final name = (user?.displayName ?? '').trim();
    if (name.isNotEmpty) return name.split(RegExp(r'\s+')).first;
    final email = (user?.email ?? '').trim();
    if (email.contains('@')) return email.split('@').first;
    return 'there';
  }

  Future<User> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final nameErr = validateName(fullName);
    if (nameErr != null) throw AuthException(nameErr);

    final emailErr = validateEmail(email);
    if (emailErr != null) throw AuthException(emailErr);

    final passwordErr = validatePassword(password);
    if (passwordErr != null) throw AuthException(passwordErr);

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Account creation failed. Please try again.');
      }
      await user.updateDisplayName(fullName.trim());
      await user.reload();
      return _auth.currentUser ?? user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapError(e));
    }
  }

  Future<User> login({
    required String email,
    required String password,
  }) async {
    final emailErr = validateEmail(email);
    if (emailErr != null) throw AuthException(emailErr);
    if (password.isEmpty) {
      throw const AuthException('Enter your password.');
    }

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Could not sign in. Please try again.');
      }
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapError(e));
    }
  }

  Future<void> sendPasswordReset(String email) async {
    final emailErr = validateEmail(email);
    if (emailErr != null) throw AuthException(emailErr);

    try {
      await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapError(e));
    }
  }

  Future<void> logout() => _auth.signOut();

  String _mapError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'user-not-found':
      case 'wrong-password':
        return 'Invalid email or password.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Choose a stronger password (at least 6 characters).';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait and try again.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and retry.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not enabled in Firebase Console.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
