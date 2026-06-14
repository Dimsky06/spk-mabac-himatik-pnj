// lib/features/auth/data/models/user_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id; // Firebase UID
  final String name;
  final String username;
  final String email;
  final String role;

  const UserModel({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.role,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      id:       doc.id,
      name:     data['name']?.toString() ?? '',
      username: data['username']?.toString() ?? '',
      email:    data['email']?.toString() ?? '',
      role:     data['role']?.toString() ?? 'admin',
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name':     name,
    'username': username,
    'email':    email,
    'role':     role,
  };
}

