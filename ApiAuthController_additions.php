<?php
// TAMBAHKAN method-method ini ke ApiAuthController yang sudah ada
// app/Http/Controllers/Api/ApiAuthController.php

// Tambahkan use statement ini di bagian atas:
// use Illuminate\Support\Facades\Hash;
// use Illuminate\Support\Facades\Password;

// ── Method yang perlu ditambahkan ──────────────────────────────────

    public function me(Request $request): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => [
                'user' => $request->user(),
                'role' => $request->user()->role ?? 'admin',
            ],
        ]);
    }

    public function changePassword(Request $request): JsonResponse
    {
        $request->validate([
            'current_password'          => 'required',
            'new_password'              => 'required|min:8|confirmed',
            'new_password_confirmation' => 'required',
        ]);

        if (!Hash::check($request->current_password, $request->user()->password)) {
            return response()->json([
                'success' => false,
                'message' => 'Password lama tidak sesuai.',
            ], 422);
        }

        $request->user()->update([
            'password' => Hash::make($request->new_password),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Password berhasil diubah.',
        ]);
    }

    public function forgotPassword(Request $request): JsonResponse
    {
        $request->validate(['email' => 'required|email']);

        $status = Password::sendResetLink($request->only('email'));

        return response()->json([
            'success' => $status === Password::RESET_LINK_SENT,
            'message' => __($status),
        ], $status === Password::RESET_LINK_SENT ? 200 : 400);
    }

// ── Tambahkan juga di routes/api.php (LUAR grup auth:sanctum) ─────
// Route::post('/forgot-password', [ApiAuthController::class, 'forgotPassword']);
//
// Di DALAM grup auth:sanctum:
// Route::get('/me',               [ApiAuthController::class, 'me']);
// Route::post('/change-password', [ApiAuthController::class, 'changePassword']);
// Route::post('/chat',            [ApiChatbotController::class, 'chat']);
