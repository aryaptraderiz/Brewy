// lib/models/user_model.dart
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

class BrewyUser {
  final String uid;
  final String name;
  final String email;
  final String role; // superadmin | admin | kasir
  final bool active;

  BrewyUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.active = true,
  });

  bool get isSuperadmin => role == 'superadmin';
  bool get isAdmin      => role == 'admin' || role == 'superadmin';
  bool get isKasir      => role == 'kasir';

  // Akses per fitur
  bool get canAccessDashboard  => isAdmin;
  bool get canAccessInventory  => isAdmin;
  bool get canAccessProducts   => isAdmin;
  bool get canAccessReport     => isAdmin;
  bool get canAccessSettings   => isSuperadmin;

  Map<String, dynamic> toFirestore() => {
    'uid': uid, 'name': name, 'email': email,
    'role': role, 'active': active,
  };

  factory BrewyUser.fromFirestore(DocumentSnapshot doc) {
    final m = doc.data() as Map<String, dynamic>;
    return BrewyUser(
      uid:    m['uid']   ?? doc.id,
      name:   m['name']  ?? '',
      email:  m['email'] ?? '',
      role:   m['role']  ?? 'kasir',
      active: m['active'] ?? true,
    );
  }

  // Default role berdasarkan email
  static String roleFromEmail(String email) {
    if (email.contains('superadmin')) return 'superadmin';
    if (email.contains('manajer') || email.contains('admin')) return 'admin';
    return 'kasir';
  }
}
