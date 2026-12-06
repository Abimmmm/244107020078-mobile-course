import 'package:campus_notes/core/failures.dart';
import 'package:campus_notes/features/chat/domain/entities/chat_message.dart';
import 'package:campus_notes/features/chat/domain/repositories/ai_repository.dart';
import 'package:campus_notes/features/chat/presentation/providers/chat_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class SequencedAiRepository implements AiRepository {
  SequencedAiRepository(this.handler);

  final Future<String> Function(String prompt) handler;

  @override
  Future<String> ask(String prompt) {
    return handler(prompt);
  }
}

ProviderContainer createContainer(AiRepository repository) {
  final container = ProviderContainer(
    overrides: [aiRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('send menambah pesan user dan jawaban asisten', () async {
    final container = createContainer(
      SequencedAiRepository((_) async => 'Jawaban dari AI.'),
    );

    await container.read(chatProvider.notifier).send('  Apa itu Riverpod?  ');
    final state = container.read(chatProvider);

    expect(state.messages, hasLength(2));
    expect(state.messages.first.role, ChatRole.user);
    expect(state.messages.first.text, 'Apa itu Riverpod?');
    expect(state.messages.last.role, ChatRole.assistant);
    expect(state.messages.last.text, 'Jawaban dari AI.');
    expect(state.messages.last.isError, isFalse);
    expect(state.isSending, isFalse);
    expect(state.failedQuestion, isNull);
  });

  test('pertanyaan kosong tidak menambah pesan', () async {
    final container = createContainer(
      SequencedAiRepository((_) async => 'Tidak dipakai'),
    );

    await container.read(chatProvider.notifier).send('   ');

    expect(container.read(chatProvider).messages, isEmpty);
  });

  test('kegagalan menghasilkan pesan error dan failedQuestion', () async {
    final container = createContainer(
      SequencedAiRepository(
        (_) async => throw const FailureException(
          NetworkFailure('API key belum diatur.'),
        ),
      ),
    );

    await container.read(chatProvider.notifier).send('Halo');
    final state = container.read(chatProvider);

    expect(state.messages, hasLength(2));
    expect(state.messages.last.isError, isTrue);
    expect(state.messages.last.text, 'API key belum diatur.');
    expect(state.failedQuestion, 'Halo');
    expect(state.isSending, isFalse);
  });

  test('retry menghapus pesan error lalu mencoba lagi', () async {
    var attempts = 0;

    final container = createContainer(
      SequencedAiRepository((_) async {
        attempts++;

        if (attempts == 1) {
          throw const FailureException(NetworkFailure('AI sibuk.'));
        }

        return 'Berhasil pada percobaan kedua.';
      }),
    );

    await container.read(chatProvider.notifier).send('Halo');
    expect(container.read(chatProvider).messages.last.isError, isTrue);

    await container.read(chatProvider.notifier).retry();
    final state = container.read(chatProvider);

    expect(attempts, 2);
    expect(state.messages, hasLength(2));
    expect(state.messages.last.isError, isFalse);
    expect(state.messages.last.text, 'Berhasil pada percobaan kedua.');
    expect(state.failedQuestion, isNull);
  });

  test('reset mengosongkan percakapan', () async {
    final container = createContainer(
      SequencedAiRepository((_) async => 'Halo!'),
    );

    await container.read(chatProvider.notifier).send('Hai');
    expect(container.read(chatProvider).messages, hasLength(2));

    container.read(chatProvider.notifier).reset();
    expect(container.read(chatProvider).messages, isEmpty);
  });
}
