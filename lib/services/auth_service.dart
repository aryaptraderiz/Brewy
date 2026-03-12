// lib/services/auth_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import '../models/user_model.dart';

class AuthService {
  static final AuthService _i = AuthService._();
  factory AuthService() => _i;
  AuthService._();

  final _auth = FirebaseAuth.instance;
  final _db   = FirebaseFirestore.instance;

  // Stream login state
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  // Login
  Future<BrewyUser> signIn(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(), password: password);
    return _getOrCreateUser(cred.user!);
  }

  // Logout
  Future<void> signOut() => _auth.signOut();

  // Ambil atau buat dokumen user di Firestore
  Future<BrewyUser> _getOrCreateUser(User firebaseUser) async {
    final ref = _db.collection('users').doc(firebaseUser.uid);
    final snap = await ref.get();

    if (snap.exists) {
      return BrewyUser.fromFirestore(snap);
    }

    // Buat dokumen baru otomatis
    final role = BrewyUser.roleFromEmail(firebaseUser.email ?? '');
    final name = (firebaseUser.email ?? '').split('@').first;
    final user = BrewyUser(
      uid: firebaseUser.uid,
      name: name,
      email: firebaseUser.email ?? '',
      role: role,
    );
    await ref.set(user.toFirestore());
    return user;
  }

  // Ambil user dari Firestore
  Future<BrewyUser?> getUser(String uid) async {
    final snap = await _db.collection('users').doc(uid).get();
    if (!snap.exists) return null;
    return BrewyUser.fromFirestore(snap);
  }

  // Stream semua users (untuk manajemen kasir)
  Stream<List<BrewyUser>> usersStream() {
    return _db.collection('users').snapshots().map((snap) =>
      snap.docs.map((d) => BrewyUser.fromFirestore(d)).toList());
  }

  // Tambah kasir baru
  Future<void> createKasir(String email, String password, String name, String role) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email, password: password);
    await _db.collection('users').doc(cred.user!.uid).set({
      'uid': cred.user!.uid,
      'name': name,
      'email': email,
      'role': role,
      'active': true,
    });
  }

  // Toggle active user
  Future<void> toggleUser(String uid, bool active) =>
    _db.collection('users').doc(uid).update({'active': active});

  // Update role
  Future<void> updateRole(String uid, String role) =>
    _db.collection('users').doc(uid).update({'role': role});

  // Hapus dokumen user dari Firestore (Firebase Auth perlu dihapus manual di console)
  Future<void> deleteUserDoc(String uid) =>
    _db.collection('users').doc(uid).delete();
}
