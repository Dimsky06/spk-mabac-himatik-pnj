// lib/app/routes.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/public/screens/public_result_screen.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/forgot_password_screen.dart';
import '../features/auth/providers/auth_provider.dart';

import '../features/dashboard/screens/dashboard_screen.dart';

import '../features/staff/screens/staff_list_screen.dart';
import '../features/staff/screens/staff_form_screen.dart';
import '../features/staff/data/models/staff_model.dart';

import '../features/divisi/screens/divisi_list_screen.dart';
import '../features/divisi/screens/divisi_form_screen.dart';
import '../features/divisi/data/models/divisi_model.dart';

import '../features/kriteria/screens/kriteria_screen.dart';

import '../features/penilaian/screens/penilaian_list_screen.dart';
import '../features/penilaian/screens/penilaian_form_screen.dart';

import '../features/hasil/screens/hasil_screen.dart';
import '../features/hasil/screens/hasil_detail_matrix_screen.dart';

import '../features/chatbot/screens/chatbot_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final isLoggedIn = authState.status == AuthStatus.authenticated;

      final loc = state.matchedLocation;

      final publicRoutes = [
        '/',
        '/login',
        '/forgot-password',
        '/splash',
      ];

      final isPublic = publicRoutes.contains(loc);

      if (!isLoggedIn && !isPublic) {
        return '/login';
      }

      if (isLoggedIn && loc == '/login') {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      // Public Result Page
      GoRoute(
        path: '/',
        builder: (_, __) => const PublicResultScreen(),
      ),

      // Optional Splash
      GoRoute(
        path: '/splash',
        builder: (_, __) => const SplashScreen(),
      ),

      // Auth
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, __) => const ForgotPasswordScreen(),
      ),

      // Dashboard Admin
      GoRoute(
        path: '/dashboard',
        builder: (_, __) => const DashboardScreen(),
      ),

      // Staff
      GoRoute(
        path: '/staff',
        builder: (_, __) => const StaffListScreen(),
      ),
      GoRoute(
        path: '/staff/form',
        builder: (_, state) {
          final staff = state.extra as StaffModel?;

          return StaffFormScreen(
            existingStaff: staff,
          );
        },
      ),

      // Divisi
      GoRoute(
        path: '/divisi',
        builder: (_, __) => const DivisiListScreen(),
      ),
      GoRoute(
        path: '/divisi/form',
        builder: (_, state) {
          final divisi = state.extra as DivisiModel?;

          return DivisiFormScreen(
            existing: divisi,
          );
        },
      ),

      // Kriteria
      GoRoute(
        path: '/kriteria',
        builder: (_, __) => const KriteriaScreen(),
      ),

      // Penilaian
      GoRoute(
        path: '/penilaian',
        builder: (_, __) => const PenilaianListScreen(),
      ),
      GoRoute(
        path: '/penilaian/input',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;

          return PenilaianFormScreen(
            preselectedStaff: extra?['staff'] as StaffModel?,
            preselectedPeriode: extra?['periode'] as String?,
          );
        },
      ),

      // Hasil Ranking
      GoRoute(
        path: '/hasil',
        builder: (_, __) => const HasilScreen(),
      ),

      // Detail Matriks MABAC
      GoRoute(
        path: '/hasil/detail',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;

          return HasilDetailMatrixScreen(
            periode: extra?['periode']?.toString() ?? '',
            divisiId: extra?['divisiId']?.toString() ?? '',
            divisiNama: extra?['divisiNama']?.toString() ?? '',
          );
        },
      ),

      // Chatbot
      GoRoute(
        path: '/chatbot',
        builder: (_, __) => const ChatbotScreen(),
      ),
    ],
  );
});
