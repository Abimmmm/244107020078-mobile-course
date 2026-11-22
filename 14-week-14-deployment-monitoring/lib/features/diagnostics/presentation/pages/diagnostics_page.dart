import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/app_info.dart';
import '../../../../core/monitoring/crash_log.dart';
import '../../../../core/monitoring/monitoring_providers.dart';

class DiagnosticsPage extends ConsumerWidget {
  const DiagnosticsPage({super.key});

  static const simulateErrorKey = Key('simulate-error-button');
  static const clearLogsKey = Key('clear-crash-logs-button');

  Future<void> _simulateError(BuildContext context, WidgetRef ref) async {
    await ref
        .read(monitoringServiceProvider)
        .capture(
          StateError('Contoh error untuk menguji monitoring'),
          StackTrace.current,
        );
    ref.invalidate(crashLogsProvider);

    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Error contoh dicatat.')));
    }
  }

  Future<void> _clearLogs(BuildContext context, WidgetRef ref) async {
    await ref.read(crashLogStoreProvider).clear();
    ref.invalidate(crashLogsProvider);

    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Log error dihapus.')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(crashLogsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Diagnostik & Monitoring')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('Versi aplikasi'),
                  subtitle: Text(AppInfo.version),
                  trailing: Chip(label: Text(AppInfo.channel)),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.lock_outline),
                  title: Text('Log lokal'),
                  subtitle: Text(
                    'Maksimal 10 error terakhir. Tidak dikirim ke server dan '
                    'tidak memuat data pribadi.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: simulateErrorKey,
                onPressed: () => _simulateError(context, ref),
                icon: const Icon(Icons.bug_report),
                label: const Text('Simulasikan error'),
              ),
              OutlinedButton.icon(
                key: clearLogsKey,
                onPressed: () => _clearLogs(context, ref),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus log'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text('Riwayat error', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          logsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => Text('Gagal membaca log: $error'),
            data: (logs) => logs.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('Belum ada error tercatat.'),
                  )
                : Column(
                    children: [for (final log in logs) _CrashLogTile(log: log)],
                  ),
          ),
        ],
      ),
    );
  }
}

class _CrashLogTile extends StatelessWidget {
  const _CrashLogTile({required this.log});

  final CrashLog log;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: ListTile(
        leading: Icon(
          log.fatal ? Icons.error : Icons.warning_amber,
          color: log.fatal
              ? theme.colorScheme.error
              : theme.colorScheme.tertiary,
        ),
        title: Text(log.message, maxLines: 3, overflow: TextOverflow.ellipsis),
        subtitle: Text(_formatDateTime(log.occurredAt)),
        trailing: log.fatal
            ? Chip(
                label: const Text('fatal'),
                backgroundColor: theme.colorScheme.errorContainer,
              )
            : null,
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} $hour:$minute';
  }
}
