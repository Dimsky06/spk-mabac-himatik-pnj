// lib/core/firebase/firebase_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseService {
  static FirebaseFirestore get db => FirebaseFirestore.instance;
  static FirebaseAuth get auth => FirebaseAuth.instance;

  // Collections
  static CollectionReference get users     => db.collection('users');
  static CollectionReference get divisi    => db.collection('divisi');
  static CollectionReference get staff     => db.collection('staff');
  static CollectionReference get kriteria  => db.collection('kriteria');
  static CollectionReference get penilaian => db.collection('penilaian');
  static CollectionReference get hasil     => db.collection('hasil');
  static CollectionReference get periode   => db.collection('periode');
}

// Helper error message
String parseFirebaseError(dynamic error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      case 'network-request-failed':
        return 'Tidak dapat terhubung ke server.';
      default:
        return error.message ?? 'Terjadi kesalahan.';
    }
  }
  return 'Terjadi kesalahan. Coba lagi.';
}

