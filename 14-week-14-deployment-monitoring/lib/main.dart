import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/monitoring/monitoring_providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();
  container.read(monitoringServiceProvider).installGlobalHandlers();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const CampusNotesApp(),
    ),
  );
}
