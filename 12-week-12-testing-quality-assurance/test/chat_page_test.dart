import 'package:campus_notes/core/failures.dart';
import 'package:campus_notes/features/chat/domain/repositories/ai_repository.dart';
import 'package:campus_notes/features/chat/presentation/pages/chat_page.dart';
import 'package:campus_notes/features/chat/presentation/providers/chat_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAiRepository implements AiRepository {
  FakeAiRepository({
    this.answers = const ['Jawaban palsu.'],
    this.failuresBeforeSuccess = 0,
  });

  final List<String> answers;
  final int failuresBeforeSuccess;
  int calls = 0;

  @override
  Future<String> ask(String prompt) async {
    calls++;

    if (calls <= failuresBeforeSuccess) {
      throw const FailureException(NetworkFailure('Layanan AI sibuk.'));
    }

    return answers[(calls - failuresBeforeSuccess - 1) % answers.length];
  }
}

Future<void> pumpChatPage(
  WidgetTester tester,
  FakeAiRepository repository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [aiRepositoryProvider.overrideWithValue(repository)],
      child: const MaterialApp(home: ChatPage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan empty state dan saran pertanyaan', (tester) async {
    await pumpChatPage(tester, FakeAiRepository());

    expect(find.text('Asisten Kampus'), findsNWidgets(2));
    expect(find.text('Apa tips belajar efektif?'), findsOneWidget);
    expect(find.byKey(const Key('chat-input-field')), findsOneWidget);
  });

  testWidgets('mengirim pertanyaan dan menampilkan jawaban', (tester) async {
    final repository = FakeAiRepository(
      answers: const ['Gunakan teknik Pomodoro.'],
    );
    await pumpChatPage(tester, repository);

    await tester.enterText(
      find.byKey(const Key('chat-input-field')),
      'Apa tips belajar?',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();

    expect(find.text('Apa tips belajar?'), findsOneWidget);
    expect(find.text('Gunakan teknik Pomodoro.'), findsOneWidget);
    expect(repository.calls, 1);
  });

  testWidgets('menampilkan fallback error dan tombol coba lagi', (
    tester,
  ) async {
    await pumpChatPage(tester, FakeAiRepository(failuresBeforeSuccess: 1));

    await tester.enterText(find.byKey(const Key('chat-input-field')), 'Halo');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();

    expect(find.text('Layanan AI sibuk.'), findsOneWidget);
    expect(find.byKey(const Key('chat-retry-button')), findsOneWidget);
  });

  testWidgets('tombol coba lagi mengulang pertanyaan terakhir', (tester) async {
    final repository = FakeAiRepository(
      answers: const ['Berhasil pada percobaan kedua.'],
      failuresBeforeSuccess: 1,
    );
    await pumpChatPage(tester, repository);

    await tester.enterText(find.byKey(const Key('chat-input-field')), 'Halo');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chat-retry-button')));
    await tester.pumpAndSettle();

    expect(find.text('Berhasil pada percobaan kedua.'), findsOneWidget);
    expect(find.text('Layanan AI sibuk.'), findsNothing);
    expect(repository.calls, 2);
  });

  testWidgets('input kosong tidak mengirim pesan', (tester) async {
    final repository = FakeAiRepository();
    await pumpChatPage(tester, repository);

    await tester.enterText(find.byKey(const Key('chat-input-field')), '   ');
    await tester.pump();

    final button = tester.widget<IconButton>(
      find.byKey(const Key('chat-send-button')),
    );

    expect(button.onPressed, isNull);
    expect(repository.calls, 0);
  });
}
