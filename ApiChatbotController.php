<?php
// app/Http/Controllers/Api/ApiChatbotController.php
// Salin file ini ke Laravel project kamu

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\HasilMabac;
use App\Models\Kriteria;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;

class ApiChatbotController extends Controller
{
    public function chat(Request $request): JsonResponse
    {
        $request->validate([
            'message' => 'required|string|max:500',
            'history' => 'nullable|array',
            'periode' => 'nullable|string',
        ]);

        $periode = $request->periode ?? $this->getPeriodeTerbaru();

        // Bangun konteks dari database
        $context = $this->buildContext($periode);

        // Bangun pesan untuk Gemini
        $messages = $this->buildMessages(
            $request->message,
            $request->history ?? [],
            $context,
            $periode
        );

        // Kirim ke Gemini API
        $apiKey = config('services.gemini.key');
        $response = Http::withHeaders(['Content-Type' => 'application/json'])
            ->timeout(30)
            ->post(
                "https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key={$apiKey}",
                ['contents' => $messages]
            );

        if ($response->failed()) {
            return response()->json([
                'success' => false,
                'message' => 'Layanan AI sedang tidak tersedia.',
            ], 503);
        }

        $aiReply = $response->json('candidates.0.content.parts.0.text')
            ?? 'Maaf, saya tidak bisa memproses pertanyaan itu sekarang.';

        return response()->json([
            'success' => true,
            'data' => [
                'reply'   => $aiReply,
                'periode' => $periode,
            ],
        ]);
    }

    // ── Private helpers ────────────────────────────────────────────

    private function buildContext(string $periode): string
    {
        // Staff terbaik per divisi
        $topStaff = HasilMabac::with(['staff.divisi'])
            ->where('periode', $periode)
            ->where('terbaik', 1)
            ->orderByDesc('nilai_akhir')
            ->get()
            ->map(fn($h) => [
                'divisi'      => $h->staff->divisi->nama ?? '-',
                'kode_divisi' => $h->staff->divisi->kode ?? '-',
                'staff'       => $h->staff->nama ?? '-',
                'nim'         => $h->staff->nim ?? '-',
                'jabatan'     => $h->staff->jabatan ?? '-',
                'nilai_akhir' => round((float) $h->nilai_akhir, 4),
            ]);

        // Semua ranking
        $allRanking = HasilMabac::with(['staff.divisi'])
            ->where('periode', $periode)
            ->orderBy('divisi_id')
            ->orderBy('peringkat')
            ->get()
            ->map(fn($h) => [
                'divisi'      => $h->staff->divisi->nama ?? '-',
                'kode_divisi' => $h->staff->divisi->kode ?? '-',
                'staff'       => $h->staff->nama ?? '-',
                'jabatan'     => $h->staff->jabatan ?? '-',
                'nilai_akhir' => round((float) $h->nilai_akhir, 4),
                'peringkat'   => $h->peringkat,
                'terbaik'     => (bool) $h->terbaik,
            ]);

        // Kriteria
        $kriteria = Kriteria::select('kode', 'nama', 'bobot', 'tipe')
            ->orderBy('kode')
            ->get();

        return json_encode([
            'periode'       => $periode,
            'staff_terbaik_per_divisi' => $topStaff,
            'semua_ranking' => $allRanking,
            'kriteria_penilaian' => $kriteria,
            'total_staff_dinilai' => $allRanking->count(),
        ], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE);
    }

    private function buildMessages(
        string $userMsg,
        array $history,
        string $context,
        string $periode
    ): array {
        $systemPrompt = <<<EOT
Kamu adalah HIMATIK-AI, asisten cerdas Sistem Pendukung Keputusan (SPK) HIMATIK YUGARTHA.
Tugasmu membantu pengguna memahami hasil ranking staff menggunakan metode MABAC.

PANDUAN JAWABAN:
- Jawab dalam Bahasa Indonesia yang ramah, jelas, dan mudah dipahami
- Gunakan HANYA data yang diberikan di bawah. Jangan mengarang data
- Format angka nilai_akhir dengan 4 desimal (contoh: +0.3235)
- Nilai MABAC positif = performa di atas rata-rata divisi (bagus)
- Nilai MABAC negatif = performa di bawah rata-rata divisi (perlu ditingkatkan)
- Jika ditanya staff tertentu, cari di semua_ranking
- Jika ditanya divisi tertentu, filter semua_ranking berdasarkan divisi
- Boleh gunakan emoji secukupnya untuk membuat jawaban lebih menarik
- Jika pertanyaan tidak relevan dengan data SPK, tetap jawab dengan ramah

TENTANG METODE MABAC:
- MABAC = Multi-Attributive Border Approximation Area Comparison
- Langkah: Matriks X → Normalisasi N → Berbobot V → Batas Area G → Jarak Q → Nilai Si
- Staff di atas BAA (Batas Area Aproksimasi) = unggul, di bawah = perlu peningkatan

DATA REAL-TIME PERIODE $periode:
$context
EOT;

        $contents = [];

        // System prompt sebagai turn pertama
        $contents[] = [
            'role'  => 'user',
            'parts' => [['text' => $systemPrompt]],
        ];
        $contents[] = [
            'role'  => 'model',
            'parts' => [['text' => 'Siap! Saya HIMATIK-AI. Silakan tanyakan apa saja tentang ranking staff HIMATIK YUGARTHA. 🎓']],
        ];

        // Riwayat chat sebelumnya (maks 10 terakhir agar tidak overflow)
        $recentHistory = array_slice($history, -10);
        foreach ($recentHistory as $h) {
            $contents[] = [
                'role'  => ($h['role'] === 'user') ? 'user' : 'model',
                'parts' => [['text' => $h['content'] ?? '']],
            ];
        }

        // Pesan terbaru dari user
        $contents[] = [
            'role'  => 'user',
            'parts' => [['text' => $userMsg]],
        ];

        return $contents;
    }

    private function getPeriodeTerbaru(): string
    {
        return HasilMabac::max('periode') ?? now()->format('Y-m');
    }
}
