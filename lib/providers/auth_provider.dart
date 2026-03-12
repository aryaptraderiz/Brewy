// lib/providers/auth_provider.dart
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final _svc = AuthService();

  BrewyUser? _user;
  bool _loading = false;
  String? _error;

  BrewyUser? get user     => _user;
  bool get loading        => _loading;
  String? get error       => _error;
  bool get isLoggedIn     => _user != null;

  AuthProvider() {
    // Listen perubahan auth state
    _svc.authStateChanges.listen((firebaseUser) async {
      if (firebaseUser == null) {
        _user = null;
      } else {
        _user = await _svc.getUser(firebaseUser.uid);
      }
      notifyListeners();
    });
  }

  Future<bool> signIn(String email, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _svc.signIn(email, password);
      if (_user != null && !_user!.active) {
        await _svc.signOut();
        _user = null;
        _error = 'Akun ini dinonaktifkan. Hubungi superadmin.';
        return false;
      }
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _friendlyError(e.code);
      return false;
    } catch (e) {
      _error = 'Terjadi kesalahan. Coba lagi.';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _svc.signOut();
    _user = null;
    notifyListeners();
  }

  // Register akun baru (kasir)
  Future<void> register(String name, String email, String password) async {
    await _svc.createKasir(email, password, name, 'kasir');
    // Auto login setelah register
    await signIn(email, password);
  }

  String _friendlyError(String code) {
    switch (code) {
      case 'user-not-found':    return 'Email tidak ditemukan.';
      case 'wrong-password':    return 'Password salah.';
      case 'invalid-email':     return 'Format email tidak valid.';
      case 'user-disabled':     return 'Akun dinonaktifkan.';
      case 'too-many-requests': return 'Terlalu banyak percobaan. Coba lagi nanti.';
      case 'invalid-credential':return 'Email atau password salah.';
      default:                  return 'Login gagal: $code';
    }
  }
}
