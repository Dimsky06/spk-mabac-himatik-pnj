// lib/features/chatbot/screens/chatbot_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/chat_message_model.dart';
import '../providers/chatbot_provider.dart';
import '../../hasil/data/repositories/hasil_repository.dart';
import '../../../shared/theme/app_theme.dart';

class ChatbotScreen extends ConsumerStatefulWidget {
  const ChatbotScreen({super.key});

  @override
  ConsumerState<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends ConsumerState<ChatbotScreen> {
  final _controller = TextEditingController();
  final _scrollCtrl = ScrollController();

  bool _sending = false;
  String? _periode;

  @override
  void initState() {
    super.initState();
    _loadPeriode();
  }

  Future<void> _loadPeriode() async {
    try {
      final list = await ref.read(hasilRepositoryProvider).getPeriodeList();

      if (list.isNotEmpty && mounted) {
        setState(() => _periode = list.first);
      }
    } catch (_) {
      // Jika periode gagal dimuat, chatbot tetap bisa berjalan sebagai asisten umum.
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  List<String> _getSuggestions(List<ChatMessage> messages) {
    final userMessages =
        messages.where((m) => m.role == MessageRole.user).toList();

    if (userMessages.isEmpty) {
      return [
        'Siapa staff terbaik keseluruhan?',
        'Top 3 Biro Kreatif',
        'Jelaskan metode MABAC',
        'Berapa jumlah data ranking?',
      ];
    }

    final lastQuestion = userMessages.last.content.toLowerCase();

    if (lastQuestion.contains('terbaik') ||
        lastQuestion.contains('tertinggi') ||
        lastQuestion.contains('nilai tertinggi')) {
      return [
        'Tampilkan Top 3 keseluruhan',
        'Tampilkan ranking per divisi',
        'Top 3 Biro Kreatif',
        'Apa arti nilai akhir?',
      ];
    }

    if (lastQuestion.contains('top 3') ||
        lastQuestion.contains('top tiga') ||
        lastQuestion.contains('ranking') ||
        lastQuestion.contains('peringkat') ||
        lastQuestion.contains('hasil')) {
      return [
        'Siapa staff terbaik dari ranking itu?',
        'Tampilkan 5 besar',
        'Apa arti nilai negatif?',
        'Jelaskan nilai akhirnya',
      ];
    }

    if (lastQuestion.contains('mabac') || lastQuestion.contains('metode')) {
      return [
        'Apa itu BAA?',
        'Bagaimana nilai akhir dihitung?',
        'Apa arti nilai negatif?',
        'Kenapa nilai tertinggi jadi terbaik?',
      ];
    }

    if (lastQuestion.contains('jumlah') || lastQuestion.contains('berapa')) {
      return [
        'Tampilkan ranking semua divisi',
        'Siapa staff terbaik keseluruhan?',
        'Top 3 Biro Kreatif',
        'Jelaskan metode MABAC',
      ];
    }

    if (lastQuestion.contains('biro kreatif') ||
        lastQuestion.contains('kreatif') ||
        lastQuestion.contains('krtf')) {
      return [
        'Siapa terbaik di Biro Kreatif?',
        'Top 3 Biro Kreatif',
        'Tampilkan 5 besar Biro Kreatif',
        'Apa arti nilai akhir?',
      ];
    }

    if (lastQuestion.contains('kesekretariatan') ||
        lastQuestion.contains('kstr')) {
      return [
        'Siapa terbaik di Biro Kesekretariatan?',
        'Top 3 Biro Kesekretariatan',
        'Tampilkan 5 besar Biro Kesekretariatan',
        'Apa arti nilai negatif?',
      ];
    }

    if (lastQuestion.contains('kerohanian')) {
      return [
        'Siapa terbaik di Departemen Kerohanian?',
        'Top 3 Departemen Kerohanian',
        'Tampilkan 5 besar Departemen Kerohanian',
        'Jelaskan nilai akhirnya',
      ];
    }

    return [
      'Siapa staff terbaik keseluruhan?',
      'Top 3 Biro Kreatif',
      'Jelaskan metode MABAC',
      'Berapa jumlah data ranking?',
    ];
  }

  void _fillInput(String text) {
    _controller.text = text;
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: _controller.text.length),
    );
  }

  Future<void> _send([String? text]) async {
    final msg = (text ?? _controller.text).trim();

    if (msg.isEmpty || _sending) return;

    _controller.clear();

    setState(() => _sending = true);

    await ref.read(chatbotProvider.notifier).sendMessage(
          msg,
          periode: _periode,
        );

    if (mounted) {
      setState(() => _sending = false);
    }

    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(chatbotProvider);
    final suggestions = _getSuggestions(messages);

    ref.listen(chatbotProvider, (_, __) => _scrollToBottom());

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF818CF8)],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.smart_toy_outlined,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'HIMATIK-AI',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _periode != null ? 'Data periode $_periode' : 'Asisten SPK',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.delete_sweep_outlined,
              color: AppColors.textMuted,
            ),
            tooltip: 'Hapus riwayat',
            onPressed: () => ref.read(chatbotProvider.notifier).clearChat(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 16,
              ),
              itemCount: messages.length,
              itemBuilder: (_, i) => _ChatBubble(message: messages[i]),
            ),
          ),
          if (suggestions.isNotEmpty && !_sending) ...[
            SizedBox(
              height: 46,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: suggestions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  return ActionChip(
                    label: Text(
                      suggestions[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.border),
                    onPressed: () => _fillInput(suggestions[i]),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(
                top: BorderSide(color: AppColors.border),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(color: AppColors.textPrimary),
                      maxLines: 4,
                      minLines: 1,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Tanya tentang ranking staff...',
                        hintStyle: const TextStyle(
                          color: AppColors.textMuted,
                        ),
                        filled: true,
                        fillColor: AppColors.bg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _sending
                      ? const SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            ),
                          ),
                        )
                      : IconButton(
                          onPressed: _send,
                          icon: const Icon(Icons.send_rounded),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(44, 44),
                          ),
                        ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ChatMessage message;

  const _ChatBubble({
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == MessageRole.user;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 28,
              height: 28,
              margin: const EdgeInsets.only(right: 6, bottom: 4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF818CF8)],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.smart_toy_outlined,
                color: Colors.white,
                size: 14,
              ),
            ),
          ],
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.75,
            ),
            decoration: BoxDecoration(
              color: isUser ? AppColors.primary : AppColors.surface,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: isUser ? const Radius.circular(16) : Radius.zero,
                bottomRight: isUser ? Radius.zero : const Radius.circular(16),
              ),
              border: isUser ? null : Border.all(color: AppColors.border),
            ),
            child: message.isLoading
                ? const _TypingIndicator()
                : _MessageText(
                    text: message.content,
                    isUser: isUser,
                  ),
          ),
        ],
      ),
    );
  }
}

class _MessageText extends StatelessWidget {
  final String text;
  final bool isUser;

  const _MessageText({
    required this.text,
    required this.isUser,
  });

  @override
  Widget build(BuildContext context) {
    final color = isUser ? Colors.white : AppColors.textPrimary;
    final spans = <InlineSpan>[];

    final boldRegex = RegExp(r'\*\*(.*?)\*\*');
    int currentIndex = 0;

    for (final match in boldRegex.allMatches(text)) {
      if (match.start > currentIndex) {
        spans.add(
          TextSpan(
            text: text.substring(currentIndex, match.start),
            style: TextStyle(
              color: color,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        );
      }

      final boldText = match.group(1) ?? '';

      spans.add(
        TextSpan(
          text: boldText,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
            height: 1.5,
          ),
        ),
      );

      currentIndex = match.end;
    }

    if (currentIndex < text.length) {
      spans.add(
        TextSpan(
          text: text.substring(currentIndex),
          style: TextStyle(
            color: color,
            fontSize: 13.5,
            height: 1.5,
          ),
        ),
      );
    }

    return RichText(
      text: TextSpan(children: spans),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          final phase = (_ctrl.value - i * 0.2).clamp(0.0, 1.0);
          final opacity =
              (phase < 0.5 ? phase * 2 : (1 - phase) * 2).clamp(0.3, 1.0);

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.textSecondary.withOpacity(opacity),
            ),
          );
        }),
      ),
    );
  }
}
