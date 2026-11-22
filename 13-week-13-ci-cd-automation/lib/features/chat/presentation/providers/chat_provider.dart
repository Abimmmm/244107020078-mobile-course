import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/gemini_ai_repository.dart';
import '../../data/repositories/secure_api_key_store.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/ai_repository.dart';
import '../../domain/repositories/api_key_store.dart';
import '../../domain/usecases/ask_ai.dart';

final apiKeyStoreProvider = Provider<ApiKeyStore>((ref) {
  return SecureApiKeyStore();
});

final aiRepositoryProvider = Provider<AiRepository>((ref) {
  return GeminiAiRepository(ref.watch(apiKeyStoreProvider));
});

final askAiProvider = Provider<AskAi>((ref) {
  return AskAi(ref.watch(aiRepositoryProvider));
});

/// Status apakah API key sudah tersimpan di secure storage.
final hasApiKeyProvider = FutureProvider<bool>((ref) async {
  final key = await ref.watch(apiKeyStoreProvider).read();
  return key != null && key.trim().isNotEmpty;
}, retry: (retryCount, error) => null);

class ChatState {
  const ChatState({
    this.messages = const [],
    this.isSending = false,
    this.failedQuestion,
  });

  final List<ChatMessage> messages;
  final bool isSending;
  final String? failedQuestion;

  bool get isEmpty => messages.isEmpty;
}

class ChatNotifier extends Notifier<ChatState> {
  @override
  ChatState build() => const ChatState();

  Future<void> send(String text) async {
    final question = text.trim();

    if (question.isEmpty || state.isSending) {
      return;
    }

    final userMessage = ChatMessage(
      role: ChatRole.user,
      text: question,
      createdAt: DateTime.now(),
    );

    state = ChatState(
      messages: [...state.messages, userMessage],
      isSending: true,
    );

    await _ask(question);
  }

  Future<void> retry() async {
    final question = state.failedQuestion;

    if (question == null || state.isSending) {
      return;
    }

    state = ChatState(
      messages: state.messages.where((message) => !message.isError).toList(),
      isSending: true,
    );

    await _ask(question);
  }

  void reset() {
    state = const ChatState();
  }

  Future<void> _ask(String question) async {
    final result = await ref.read(askAiProvider).call(question);

    if (result.failure != null) {
      state = ChatState(
        messages: [
          ...state.messages,
          ChatMessage(
            role: ChatRole.assistant,
            text: result.failure!.message,
            createdAt: DateTime.now(),
            isError: true,
          ),
        ],
        failedQuestion: question,
      );
      return;
    }

    state = ChatState(
      messages: [
        ...state.messages,
        ChatMessage(
          role: ChatRole.assistant,
          text: result.answer!,
          createdAt: DateTime.now(),
        ),
      ],
    );
  }
}

final chatProvider = NotifierProvider<ChatNotifier, ChatState>(
  ChatNotifier.new,
);
