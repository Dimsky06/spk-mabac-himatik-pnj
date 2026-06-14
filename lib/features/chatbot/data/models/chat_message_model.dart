// lib/features/chatbot/data/models/chat_message_model.dart

import 'package:flutter/material.dart';

enum MessageRole { user, assistant }

class ChatMessage {
  final String id;
  final String content;
  final MessageRole role;
  final DateTime timestamp;
  final bool isLoading;

  const ChatMessage({
    required this.id,
    required this.content,
    required this.role,
    required this.timestamp,
    this.isLoading = false,
  });

  Map<String, dynamic> toHistoryJson() => {
    'role':    role == MessageRole.user ? 'user' : 'assistant',
    'content': content,
  };
}

// ─────────────────────────────────────────────────────────────────

