// lib/core/constants/app_constants.dart

class AppConstants {
  static const String appName    = 'HIMATIK SPK';
  static const String appTagline = 'Sistem Pendukung Keputusan Pemilihan Staff Terbaik';

  // Local storage keys (untuk biometric flag saja)
  static const String keyBioEnabled = 'biometric_enabled';

  static const String roleAdmin  = 'admin';
  static const String rolePublic = 'public';

  // Gemini — ganti dengan API key kamu
  static const String geminiApiKey = 'YOUR_GEMINI_API_KEY_HERE';
  static const String geminiUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent';
}

