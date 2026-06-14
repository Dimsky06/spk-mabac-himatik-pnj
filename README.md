# HIMATIK SPK Mobile — Setup Guide
## Flutter + Laravel Sanctum + Gemini AI

---

## STRUKTUR FILE PROYEK

```
lib/
├── main.dart
├── app/
│   ├── app.dart
│   └── routes.dart
├── core/
│   ├── constants/
│   │   ├── api_constants.dart      ← GANTI baseUrl di sini
│   │   └── app_constants.dart      ← GANTI GEMINI_API_KEY di sini
│   ├── network/
│   │   └── api_client.dart
│   └── storage/
│       └── secure_storage.dart
├── features/
│   ├── auth/           (login, splash, forgot password)
│   ├── dashboard/      (halaman utama)
│   ├── staff/          (CRUD staff)
│   ├── divisi/         (CRUD divisi)
│   ├── kriteria/       (lihat & edit bobot)
│   ├── penilaian/      (input nilai C1-C10)
│   ├── hasil/          (ranking MABAC per divisi)
│   └── chatbot/        (HIMATIK-AI)
└── shared/
    ├── theme/app_theme.dart
    └── widgets/        (stat_card, app_logo, dll)
```

---

## LANGKAH SETUP

### 1. Install dependencies Flutter

```bash
cd C:\flutter_project\himatik_spk
flutter pub get
```

### 2. Konfigurasi URL & API Key

Edit `lib/core/constants/api_constants.dart`:
```dart
static const String baseUrl = 'https://daffasyarif.xo.je/api';
```

Edit `lib/core/constants/app_constants.dart`:
```dart
static const String geminiApiKey = 'AIza...your_key_here';
```

### 3. Android Manifest

Salin isi `android_manifest.xml` → ganti `android/app/src/main/AndroidManifest.xml`

Buat file `android/app/src/main/res/xml/network_security_config.xml`:
Salin isi dari `network_security_config.xml` yang disediakan.

### 4. Tambahkan endpoint di Laravel

**a. Salin `ApiChatbotController.php`** ke:
`app/Http/Controllers/Api/ApiChatbotController.php`

**b. Tambahkan method dari `ApiAuthController_additions.php`** ke controller auth yang sudah ada.

**c. Update `routes/api.php`** — tambahkan di bagian yang sesuai:
```php
// Di luar auth:sanctum:
Route::post('/forgot-password', [ApiAuthController::class, 'forgotPassword']);

// Di dalam auth:sanctum:
Route::get('/me',               [ApiAuthController::class, 'me']);
Route::post('/change-password', [ApiAuthController::class, 'changePassword']);
Route::post('/chat',            [ApiChatbotController::class, 'chat']);
```

**d. Tambahkan Gemini key di `.env` Laravel:**
```
GEMINI_API_KEY=AIza...your_key_here
```

**e. Tambahkan di `config/services.php`:**
```php
'gemini' => [
    'key' => env('GEMINI_API_KEY'),
],
```

### 5. Jalankan aplikasi

```bash
flutter run
```

---

## FITUR YANG TERSEDIA

| Fitur | Screen | Status |
|-------|--------|--------|
| Login | `/login` | ✅ |
| Lupa Password | `/forgot-password` | ✅ |
| Biometric Login | Splash auto-detect | ✅ |
| Secure Token | flutter_secure_storage | ✅ |
| Dashboard | `/dashboard` | ✅ |
| CRUD Staff | `/staff`, `/staff/form` | ✅ |
| CRUD Divisi | `/divisi`, `/divisi/form` | ✅ |
| Edit Kriteria/Bobot | `/kriteria` | ✅ |
| Input Penilaian | `/penilaian/input` | ✅ |
| Hitung MABAC | tombol di `/penilaian` | ✅ |
| Hasil Ranking | `/hasil` | ✅ |
| AI Chatbot | `/chatbot` | ✅ |

---

## CARA DAPATKAN GEMINI API KEY (GRATIS)

1. Buka https://aistudio.google.com/app/apikey
2. Klik "Create API Key"
3. Pilih project Google Cloud (atau buat baru)
4. Copy key → paste di `app_constants.dart` dan `.env` Laravel

---

## TROUBLESHOOTING

**Error: `DioException - Connection refused`**
→ Pastikan `baseUrl` di `api_constants.dart` sudah benar
→ Cek InfinityFree hosting aktif

**Error: `MissingPluginException local_auth`**
→ Jalankan `flutter clean && flutter pub get`
→ Pastikan `AndroidManifest.xml` sudah punya permission USE_BIOMETRIC

**Error: `type 'Null' is not subtype of 'String'`**
→ Periksa response JSON dari Laravel, pastikan field tidak null
→ Semua model sudah menggunakan null-safe parsing (`?.toString() ?? ''`)

**Chatbot jawab "tidak tersedia"**
→ Cek GEMINI_API_KEY di `.env` Laravel sudah diisi
→ Pastikan `config/services.php` sudah di-update
→ Jalankan `php artisan config:clear` di Laravel

**Biometric tidak muncul**
→ Biometric hanya aktif jika user sudah login minimal sekali
→ User harus klik "Aktifkan" saat dialog muncul setelah login pertama

---

## DEPENDENCIES (pubspec.yaml)

```yaml
flutter_riverpod: ^2.5.1    # State management
dio: ^5.4.3                  # HTTP client
flutter_secure_storage: ^9.0.0  # Token storage
local_auth: ^2.3.0           # Biometric
go_router: ^13.2.0           # Routing
shimmer: ^3.0.0              # Loading effect
fl_chart: ^0.68.0            # Chart (opsional)
intl: ^0.19.0                # Format tanggal
equatable: ^2.0.5            # Model equality
shared_preferences: ^2.2.3   # Preferences
```
