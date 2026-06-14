# fix_firebase.ps1

# 1. Fix semua dart files
Get-ChildItem -Path lib -Recurse -Filter *.dart | ForEach-Object {
    $content = Get-Content $_.FullName -Raw -Encoding UTF8
    $content = $content -replace "import '.*core/network/api_client\.dart';\r?\n", ""
    $content = $content -replace "import '.*core/storage/secure_storage\.dart';\r?\n", ""
    $content = $content -replace "import '.*core/constants/api_constants\.dart';\r?\n", ""
    $content = $content -replace "parseErrorMessage", "parseFirebaseError"
    Set-Content $_.FullName $content -Encoding UTF8
}
Write-Host "Step 1 done: fixed imports and functions"

# 2. Fix staff_form_screen types
$f = "lib\features\staff\screens\staff_form_screen.dart"
if (Test-Path $f) {
    $c = Get-Content $f -Raw -Encoding UTF8
    $c = $c -replace "int\? _selectedDivisiId", "String? _selectedDivisiId"
    $c = $c -replace "DropdownButtonFormField<int>", "DropdownButtonFormField<String>"
    Set-Content $f $c -Encoding UTF8
    Write-Host "Step 2 done: fixed staff_form_screen"
}

# 3. Fix penilaian_form_screen types
$f = "lib\features\penilaian\screens\penilaian_form_screen.dart"
if (Test-Path $f) {
    $c = Get-Content $f -Raw -Encoding UTF8
    $c = $c -replace "Map<int, int> _nilaiMap", "Map<String, int> _nilaiMap"
    $c = $c -replace "Map<int,int> _nilaiMap", "Map<String, int> _nilaiMap"
    Set-Content $f $c -Encoding UTF8
    Write-Host "Step 3 done: fixed penilaian_form_screen"
}

# 4. Fix splash_screen
$splashContent = "// lib/features/auth/screens/splash_screen.dart`n`nimport 'package:flutter/material.dart';`nimport 'package:flutter_riverpod/flutter_riverpod.dart';`nimport 'package:go_router/go_router.dart';`nimport '../providers/auth_provider.dart';`nimport '../../../shared/theme/app_theme.dart';`nimport '../../../shared/widgets/app_logo.dart';`n`nclass SplashScreen extends ConsumerStatefulWidget {`n  const SplashScreen({super.key});`n`n  @override`n  ConsumerState<SplashScreen> createState() => _SplashScreenState();`n}`n`nclass _SplashScreenState extends ConsumerState<SplashScreen>`n    with SingleTickerProviderStateMixin {`n  late final AnimationController _animCtrl;`n  late final Animation<double> _fadeAnim;`n`n  @override`n  void initState() {`n    super.initState();`n    _animCtrl = AnimationController(`n        vsync: this, duration: const Duration(milliseconds: 800));`n    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn);`n    _animCtrl.forward();`n    _checkAuth();`n  }`n`n  @override`n  void dispose() { _animCtrl.dispose(); super.dispose(); }`n`n  Future<void> _checkAuth() async {`n    await Future.delayed(const Duration(milliseconds: 1200));`n    if (!mounted) return;`n    final ok = await ref.read(authProvider.notifier).tryBiometricLogin();`n    if (ok) { if (mounted) context.go('/dashboard'); return; }`n    final authState = ref.read(authProvider);`n    if (authState.status == AuthStatus.authenticated) {`n      if (mounted) context.go('/dashboard');`n    } else {`n      if (mounted) context.go('/login');`n    }`n  }`n`n  @override`n  Widget build(BuildContext context) {`n    return Scaffold(`n      body: FadeTransition(`n        opacity: _fadeAnim,`n        child: Center(`n          child: Column(`n            mainAxisAlignment: MainAxisAlignment.center,`n            children: [`n              const AppLogo(size: 80),`n              const SizedBox(height: 16),`n              RichText(`n                text: const TextSpan(`n                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),`n                  children: [`n                    TextSpan(text: 'HIMATIK', style: TextStyle(color: AppColors.textPrimary)),`n                    TextSpan(text: 'SPK', style: TextStyle(color: AppColors.primary)),`n                  ],`n                ),`n              ),`n              const SizedBox(height: 6),`n              const Text('Sistem Pendukung Keputusan', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),`n              const SizedBox(height: 48),`n              const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.5)),`n            ],`n          ),`n        ),`n      ),`n    );`n  }`n}"
Set-Content "lib\features\auth\screens\splash_screen.dart" $splashContent -Encoding UTF8
Write-Host "Step 4 done: fixed splash_screen"

# 5. Fix dashboard_repository - add firestore import
$f = "lib\features\dashboard\data\repositories\dashboard_repository.dart"
if (Test-Path $f) {
    $c = Get-Content $f -Raw -Encoding UTF8
    if ($c -notmatch "cloud_firestore") {
        $c = "import 'package:cloud_firestore/cloud_firestore.dart';`n" + $c
    }
    Set-Content $f $c -Encoding UTF8
    Write-Host "Step 5 done: fixed dashboard_repository"
}

# 6. Fix chat_message_model path
$modelDir = "lib\features\chatbot\data\models"
if (-not (Test-Path $modelDir)) {
    New-Item -ItemType Directory -Path $modelDir | Out-Null
}
$dst = "lib\features\chatbot\data\models\chat_message_model.dart"
$src = "lib\features\chatbot\data\chat_message_model.dart"
if ((Test-Path $src) -and (-not (Test-Path $dst))) {
    Copy-Item $src $dst
}
if (-not (Test-Path $dst)) {
    $modelContent = "// lib/features/chatbot/data/models/chat_message_model.dart`n`nimport 'package:flutter/material.dart';`n`nenum MessageRole { user, assistant }`n`nclass ChatMessage {`n  final String id;`n  final String content;`n  final MessageRole role;`n  final DateTime timestamp;`n  final bool isLoading;`n`n  const ChatMessage({`n    required this.id,`n    required this.content,`n    required this.role,`n    required this.timestamp,`n    this.isLoading = false,`n  });`n`n  Map<String, dynamic> toHistoryJson() => {`n    'role': role == MessageRole.user ? 'user' : 'assistant',`n    'content': content,`n  };`n}"
    Set-Content $dst $modelContent -Encoding UTF8
}
Write-Host "Step 6 done: fixed chat_message_model"

# 7. Add firebase_service import to screens that need parseFirebaseError
$screens = @(
    "lib\features\auth\screens\forgot_password_screen.dart",
    "lib\features\staff\screens\staff_list_screen.dart",
    "lib\features\staff\screens\staff_form_screen.dart",
    "lib\features\divisi\screens\divisi_list_screen.dart",
    "lib\features\divisi\screens\divisi_form_screen.dart",
    "lib\features\kriteria\screens\kriteria_screen.dart",
    "lib\features\penilaian\screens\penilaian_list_screen.dart",
    "lib\features\penilaian\screens\penilaian_form_screen.dart",
    "lib\features\hasil\screens\hasil_screen.dart"
)
foreach ($f in $screens) {
    if (Test-Path $f) {
        $c = Get-Content $f -Raw -Encoding UTF8
        if ($c -notmatch "firebase_service") {
            $c = "import '../../../core/firebase/firebase_service.dart';`n" + $c
        }
        Set-Content $f $c -Encoding UTF8
    }
}
Write-Host "Step 7 done: added firebase_service imports"

Write-Host "ALL DONE - now run: flutter pub get && flutter run"