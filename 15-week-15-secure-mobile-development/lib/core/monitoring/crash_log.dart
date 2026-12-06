import '../security/redaction.dart';

class CrashLog {
  const CrashLog({
    required this.message,
    required this.occurredAt,
    this.stack = '',
    this.fatal = false,
  });

  static const maxMessageLength = 500;
  static const maxStackLength = 2000;

  final String message;
  final String stack;
  final DateTime occurredAt;
  final bool fatal;

  factory CrashLog.fromError(
    Object error,
    StackTrace? stackTrace, {
    bool fatal = false,
    DateTime? occurredAt,
  }) {
    return CrashLog(
      message: _truncate(redactSensitive(error.toString()), maxMessageLength),
      stack: _truncate(
        redactSensitive(stackTrace?.toString() ?? ''),
        maxStackLength,
      ),
      occurredAt: occurredAt ?? DateTime.now(),
      fatal: fatal,
    );
  }

  factory CrashLog.fromJson(Map<String, dynamic> json) {
    return CrashLog(
      message: json['message'] as String? ?? '',
      stack: json['stack'] as String? ?? '',
      occurredAt:
          DateTime.tryParse(json['occurredAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      fatal: json['fatal'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'message': message,
    'stack': stack,
    'occurredAt': occurredAt.toIso8601String(),
    'fatal': fatal,
  };

  static String _truncate(String value, int maxLength) {
    if (value.length <= maxLength) {
      return value;
    }

    return '${value.substring(0, maxLength)}…';
  }
}
