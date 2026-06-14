// lib/features/chatbot/providers/chatbot_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/chat_message_model.dart';
import '../data/repositories/chatbot_repository.dart';

class ChatbotNotifier extends Notifier<List<ChatMessage>> {
  static const _welcomeId = 'welcome_msg';

  @override
  List<ChatMessage> build() => [
    ChatMessage(
      id:        _welcomeId,
      content:   '👋 Halo! Saya **HIMATIK-AI**.\n\nTanya apa saja seputar ranking staff, misalnya:\n• "Siapa terbaik di Biro Kreatif?"\n• "Top 3 divisi KSMA periode ini"\n• "Jelaskan metode MABAC"',
      role:      MessageRole.assistant,
      timestamp: DateTime.now(),
    ),
  ];

  Future<void> sendMessage(String text, {String? periode}) async {
    if (text.trim().isEmpty) return;

    final userMsg = ChatMessage(
      id:        DateTime.now().millisecondsSinceEpoch.toString(),
      content:   text.trim(),
      role:      MessageRole.user,
      timestamp: DateTime.now(),
    );

    final loadingMsg = ChatMessage(
      id:        'loading_${DateTime.now().millisecondsSinceEpoch}',
      content:   '',
      role:      MessageRole.assistant,
      timestamp: DateTime.now(),
      isLoading: true,
    );

    state = [...state, userMsg, loadingMsg];

    try {
      final history = state
          .where((m) => m.id != _welcomeId && !m.isLoading)
          .map((m) => m.toHistoryJson())
          .toList();

      final reply = await ref.read(chatbotRepositoryProvider).chat(
        message: text.trim(),
        history: history,
        periode: periode,
      );

      state = [
        ...state.where((m) => !m.isLoading),
        ChatMessage(
          id:        DateTime.now().millisecondsSinceEpoch.toString(),
          content:   reply,
          role:      MessageRole.assistant,
          timestamp: DateTime.now(),
        ),
      ];
    } catch (e) {
      state = [
        ...state.where((m) => !m.isLoading),
        ChatMessage(
          id:        'err_${DateTime.now().millisecondsSinceEpoch}',
          content:   '⚠️ Terjadi kesalahan. Coba lagi.',
          role:      MessageRole.assistant,
          timestamp: DateTime.now(),
        ),
      ];
    }
  }

  void clearChat() => state = [state.first];
}

final chatbotProvider = NotifierProvider<ChatbotNotifier, List<ChatMessage>>(
  ChatbotNotifier.new,
);

