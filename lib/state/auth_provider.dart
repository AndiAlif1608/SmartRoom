import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthProvider extends ChangeNotifier {
  FirebaseAuth? _auth;
  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider() {
    try {
      _auth = FirebaseAuth.instance;
    } catch (_) {
      _auth = null;
    }
  }

  User? get currentUser => _auth?.currentUser;
  Stream<User?> get authStateChanges =>
      _auth?.authStateChanges() ?? const Stream<User?>.empty();
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadPreferences() async {}

  Future<bool> signIn(String email, String password) async {
    if (_auth == null) {
      _errorMessage = 'Firebase Auth belum siap.';
      notifyListeners();
      return false;
    }
    _setLoading(true);
    _errorMessage = null;
    try {
      await _auth!.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message ?? 'Gagal masuk.';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> register(String email, String password) async {
    if (_auth == null) {
      _errorMessage = 'Firebase Auth belum siap.';
      notifyListeners();
      return false;
    }
    _setLoading(true);
    _errorMessage = null;
    try {
      await _auth!.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message ?? 'Gagal mendaftar.';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signUp(String email, String password) =>
      register(email, password);

  Future<void> signOut() async {
    await _auth?.signOut();
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
