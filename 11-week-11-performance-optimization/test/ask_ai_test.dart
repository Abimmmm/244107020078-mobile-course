import 'package:campus_notes/core/failures.dart';
import 'package:campus_notes/features/chat/domain/repositories/ai_repository.dart';
import 'package:campus_notes/features/chat/domain/usecases/ask_ai.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAiRepository implements AiRepository {
  FakeAiRepository({this.answer = 'Jawaban palsu.', this.error});

  final String answer;
  final Object? error;
  String? lastPrompt;

  @override
  Future<String> ask(String prompt) async {
    lastPrompt = prompt;

    if (error != null) {
      throw error!;
    }

    return answer;
  }
}

void main() {
  group('AskAi', () {
    test('menolak pertanyaan kosong tanpa memanggil AI', () async {
      final repository = FakeAiRepository();
      final result = await AskAi(repository).call('   ');

      expect(result.answer, isNull);
      expect(result.failure, isA<ValidationFailure>());
      expect(repository.lastPrompt, isNull);
    });

    test('memangkas pertanyaan sebelum dikirim', () async {
      final repository = FakeAiRepository();
      final result = await AskAi(repository).call('  Apa itu Riverpod?  ');

      expect(result.failure, isNull);
      expect(repository.lastPrompt, 'Apa itu Riverpod?');
    });

    test('meneruskan jawaban sukses', () async {
      final repository = FakeAiRepository(
        answer: 'Riverpod adalah state manager.',
      );
      final result = await AskAi(repository).call('Apa itu Riverpod?');

      expect(result.answer, 'Riverpod adalah state manager.');
      expect(result.failure, isNull);
    });

    test('menerjemahkan FailureException menjadi Failure BI', () async {
      final repository = FakeAiRepository(
        error: const FailureException(
          NetworkFailure('Layanan AI menolak permintaan (429).'),
        ),
      );
      final result = await AskAi(repository).call('Halo');

      expect(result.answer, isNull);
      expect(result.failure, isA<NetworkFailure>());
      expect(result.failure?.message, 'Layanan AI menolak permintaan (429).');
    });

    test('memberi fallback untuk error yang tidak dikenal', () async {
      final repository = FakeAiRepository(error: StateError('boom'));
      final result = await AskAi(repository).call('Halo');

      expect(result.failure, isA<NetworkFailure>());
      expect(
        result.failure?.message,
        'Layanan AI tidak dapat dihubungi. Coba lagi nanti.',
      );
    });
  });
}
