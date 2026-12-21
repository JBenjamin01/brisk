import 'package:firebase_auth/firebase_auth.dart';

/// Anonymous identity of this device.
final class AuthService {
  const new(this._auth);

  final FirebaseAuth _auth;

  /// Returns the current user id, signing in anonymously on first use.
  Future<String> ensureSignedIn() async {
    final current = _auth.currentUser;
    if (current != null) return current.uid;
    final credential = await _auth.signInAnonymously();
    return credential.user!.uid;
  }
}
