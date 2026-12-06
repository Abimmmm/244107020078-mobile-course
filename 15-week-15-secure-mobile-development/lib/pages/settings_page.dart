import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../features/chat/presentation/providers/chat_provider.dart';
import '../features/chat/presentation/widgets/api_key_dialog.dart';
import '../features/diagnostics/presentation/pages/diagnostics_page.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _editApiKey(BuildContext context, WidgetRef ref) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => const ApiKeyDialog(),
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('API key disimpan di secure storage.')),
      );
    }
  }

  Future<void> _deleteApiKey(BuildContext context, WidgetRef ref) async {
    await ref.read(apiKeyStoreProvider).clear();
    ref.invalidate(hasApiKeyProvider);

    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('API key dihapus.')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(forceOfflineProvider);
    final hasKey = ref.watch(hasApiKeyProvider);
    final hasKeyValue = hasKey.asData?.value ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionHeader('Konektivitas'),
          SwitchListTile(
            title: const Text('Force Offline'),
            subtitle: Text(
              offline ? 'Mode offline aktif' : 'Mode online aktif',
            ),
            value: offline,
            onChanged: (value) {
              ref.read(forceOfflineProvider.notifier).setOffline(value);
              ref.invalidate(postsProvider);
            },
          ),
          const Divider(),
          const _SectionHeader('Fitur AI'),
          ListTile(
            leading: const Icon(Icons.key),
            title: const Text('API Key Gemini'),
            subtitle: hasKey.when(
              loading: () => const Text('Memeriksa secure storage...'),
              error: (_, _) => const Text('Gagal membaca secure storage.'),
              data: (value) =>
                  Text(value ? 'Tersimpan di secure storage' : 'Belum diatur'),
            ),
            trailing: TextButton(
              key: const Key('set-api-key-button'),
              onPressed: () => _editApiKey(context, ref),
              child: const Text('Atur'),
            ),
          ),
          if (hasKeyValue)
            ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.error,
              ),
              title: const Text('Hapus API key'),
              onTap: () => _deleteApiKey(context, ref),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Text(
              'Kunci hanya dipakai untuk memanggil Gemini API. Jangan pernah '
              'mengirim NIK, alamat, nomor HP, atau data pribadi lain ke fitur AI.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const Divider(),
          const _SectionHeader('Diagnostik'),
          ListTile(
            key: const Key('diagnostics-button'),
            leading: const Icon(Icons.monitor_heart_outlined),
            title: const Text('Diagnostik & Monitoring'),
            subtitle: const Text('Versi, channel, dan log error lokal'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DiagnosticsPage(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}
