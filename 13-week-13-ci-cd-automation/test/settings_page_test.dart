import 'package:campus_notes/features/chat/domain/repositories/api_key_store.dart';
import 'package:campus_notes/features/chat/presentation/providers/chat_provider.dart';
import 'package:campus_notes/features/chat/presentation/widgets/api_key_dialog.dart';
import 'package:campus_notes/pages/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeApiKeyStore implements ApiKeyStore {
  FakeApiKeyStore([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> save(String value) async {
    this.value = value;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

Future<void> pumpSettingsPage(
  WidgetTester tester,
  FakeApiKeyStore store,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [apiKeyStoreProvider.overrideWithValue(store)],
      child: const MaterialApp(home: SettingsPage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan status API key belum diatur', (tester) async {
    await pumpSettingsPage(tester, FakeApiKeyStore());

    expect(find.text('Belum diatur'), findsOneWidget);
    expect(find.byKey(const Key('set-api-key-button')), findsOneWidget);
  });

  testWidgets('menolak API key kosong', (tester) async {
    await pumpSettingsPage(tester, FakeApiKeyStore());

    await tester.tap(find.byKey(const Key('set-api-key-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ApiKeyDialog.saveButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('API key tidak boleh kosong.'), findsOneWidget);
  });

  testWidgets('menyimpan API key dan menampilkan status tersimpan', (
    tester,
  ) async {
    final store = FakeApiKeyStore();
    await pumpSettingsPage(tester, store);

    await tester.tap(find.byKey(const Key('set-api-key-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(ApiKeyDialog.fieldKey),
      'AIza-fake-key-untuk-test',
    );
    await tester.tap(find.byKey(ApiKeyDialog.saveButtonKey));
    await tester.pumpAndSettle();

    expect(store.value, 'AIza-fake-key-untuk-test');
    expect(find.text('Tersimpan di secure storage'), findsOneWidget);
    expect(find.text('Hapus API key'), findsOneWidget);
  });

  testWidgets('menghapus API key mengembalikan status belum diatur', (
    tester,
  ) async {
    final store = FakeApiKeyStore('AIza-fake-key');
    await pumpSettingsPage(tester, store);

    await tester.tap(find.text('Hapus API key'));
    await tester.pumpAndSettle();

    expect(store.value, isNull);
    expect(find.text('Belum diatur'), findsOneWidget);
  });
}
