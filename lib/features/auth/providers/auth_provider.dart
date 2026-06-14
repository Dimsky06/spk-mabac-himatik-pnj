// lib/features/auth/providers/auth_provider.dart

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/user_model.dart';
import '../data/repositories/auth_repository.dart';
import '../../../../core/firebase/firebase_service.dart';
import '../../../../core/constants/app_constants.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? error;
  final bool isLoading;

  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.error,
    this.isLoading = false,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? error,
    bool? isLoading,
  }) =>
      AuthState(
        status:    status    ?? this.status,
        user:      user      ?? this.user,
        error:     error,
        isLoading: isLoading ?? this.isLoading,
      );
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    // Listen to Firebase Auth stream
    final sub = FirebaseService.auth.authStateChanges().listen((firebaseUser) async {
      if (firebaseUser == null) {
        state = const AuthState(status: AuthStatus.unauthenticated);
        return;
      }
      try {
        final doc = await FirebaseService.users.doc(firebaseUser.uid).get();
        if (doc.exists) {
          final userModel = UserModel.fromFirestore(doc);
          state = AuthState(status: AuthStatus.authenticated, user: userModel);
        } else {
          state = const AuthState(status: AuthStatus.unauthenticated);
        }
      } catch (_) {
        state = const AuthState(status: AuthStatus.unauthenticated);
      }
    });

    // Cancel subscription when provider is disposed
    ref.onDispose(() => sub.cancel());

    return const AuthState(status: AuthStatus.unknown);
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final user = await ref.read(authRepositoryProvider).login(
        email: email,
        password: password,
      );
      state = AuthState(status: AuthStatus.authenticated, user: user);
      return true;
    } catch (e) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        error: parseFirebaseError(e),
      );
      return false;
    }
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  Future<bool> tryBiometricLogin() async {
    final user = FirebaseService.auth.currentUser;
    if (user == null) return false;

    final auth = LocalAuthentication();
    final canCheck = await auth.canCheckBiometrics;
    if (!canCheck) return false;

    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(AppConstants.keyBioEnabled) ?? false;
    if (!enabled) return false;

    final authenticated = await auth.authenticate(
      localizedReason: 'Masuk ke HIMATIK SPK dengan biometrik',
      options: const AuthenticationOptions(stickyAuth: true, biometricOnly: false),
    );
    return authenticated;
  }

  Future<bool> checkBiometricAvailable() async {
    final auth = LocalAuthentication();
    return await auth.canCheckBiometrics;
  }

  Future<void> enableBiometric() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.keyBioEnabled, true);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

final currentUserProvider = Provider<UserModel?>((ref) {
  return ref.watch(authProvider).user;
});

final isAdminProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).user?.role == 'admin';
});