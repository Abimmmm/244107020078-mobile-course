enum ChatRole { user, assistant }

class ChatMessage {
  const ChatMessage({
    required this.role,
    required this.text,
    required this.createdAt,
    this.isError = false,
  });

  final ChatRole role;
  final String text;
  final DateTime createdAt;
  final bool isError;

  bool get isUser => role == ChatRole.user;
}
