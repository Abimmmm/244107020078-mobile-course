import 'package:campus_notes/core/app_info.dart';
import 'package:campus_notes/core/monitoring/crash_log.dart';
import 'package:campus_notes/core/monitoring/monitoring_providers.dart';
import 'package:campus_notes/features/diagnostics/presentation/pages/diagnostics_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_crash_log_store.dart';

Future<void> pumpDiagnostics(
  WidgetTester tester,
  FakeCrashLogStore store,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [crashLogStoreProvider.overrideWithValue(store)],
      child: const MaterialApp(home: DiagnosticsPage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan versi, channel, dan empty state', (tester) async {
    await pumpDiagnostics(tester, FakeCrashLogStore());

    expect(find.text('Diagnostik & Monitoring'), findsOneWidget);
    expect(find.text(AppInfo.version), findsOneWidget);
    expect(find.text(AppInfo.channel), findsOneWidget);
    expect(find.text('Belum ada error tercatat.'), findsOneWidget);
  });

  testWidgets('simulasi error menambah log', (tester) async {
    final store = FakeCrashLogStore();
    await pumpDiagnostics(tester, store);

    await tester.tap(find.byKey(DiagnosticsPage.simulateErrorKey));
    await tester.pumpAndSettle();

    expect(store.logs, hasLength(1));
    expect(
      find.textContaining('Contoh error untuk menguji monitoring'),
      findsOneWidget,
    );
    expect(find.text('Belum ada error tercatat.'), findsNothing);
  });

  testWidgets('hapus log mengosongkan riwayat', (tester) async {
    final store = FakeCrashLogStore()
      ..logs.add(
        CrashLog(
          message: 'error lama',
          occurredAt: DateTime(2026, 11, 20, 10, 30),
        ),
      );

    await pumpDiagnostics(tester, store);
    expect(find.text('error lama'), findsOneWidget);

    await tester.tap(find.byKey(DiagnosticsPage.clearLogsKey));
    await tester.pumpAndSettle();

    expect(store.logs, isEmpty);
    expect(find.text('Belum ada error tercatat.'), findsOneWidget);
  });
}
