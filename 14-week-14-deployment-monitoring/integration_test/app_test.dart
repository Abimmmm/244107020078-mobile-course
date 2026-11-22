import 'package:campus_notes/features/notes/presentation/widgets/add_note_dialog.dart';
import 'package:campus_notes/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('pengguna dapat menambahkan catatan', (tester) async {
    app.main();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add-note-button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(AddNoteDialog.titleFieldKey),
      'Catatan integrasi',
    );
    await tester.tap(find.byKey(AddNoteDialog.saveButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Catatan integrasi'), findsOneWidget);
  });
}
