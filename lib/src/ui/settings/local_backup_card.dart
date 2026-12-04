import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app_state.dart';
import '../../data/local_backup.dart';

class LocalBackupCard extends StatefulWidget {
  const LocalBackupCard({super.key, required this.state});

  final AppState state;

  @override
  State<LocalBackupCard> createState() => _LocalBackupCardState();
}

class _LocalBackupCardState extends State<LocalBackupCard> {
  bool _busy = false;

  Future<void> _backup() async {
    final db = widget.state.repo?.db;
    if (db == null || _busy) return;
    setState(() => _busy = true);
    try {
      final file = await const LocalBackup().create(db);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          subject: 'Odot local backup',
          text: 'Keep this file somewhere safe. It is not encrypted by Odot.',
        ),
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('backup.last', DateTime.now().millisecondsSinceEpoch);
      if (mounted) _say('Backup created. Store it somewhere safe.');
    } on Object catch (e) {
      if (mounted) _say('Backup failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final db = widget.state.repo?.db;
    if (db == null || _busy) return;
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (picked == null || !mounted) return;
    final bytes = picked.path == null
        ? null
        : await File(picked.path!).readAsBytes();
    if (bytes == null || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore this backup?'),
        content: const Text(
          'Everything currently on this device will be replaced by the backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final count = await const LocalBackup().restore(db, bytes);
      await widget.state.afterDataChanged();
      if (mounted) _say('Restored $count fields from the backup.');
    } on Object catch (e) {
      if (mounted) _say('Restore failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _say(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final local = widget.state.isLocalOnly;
    return Column(
      children: [
        ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          leading: const Icon(Icons.backup_rounded, size: 20),
          title: Text(
            local ? 'Back up local data' : 'Back up this device',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontSize: 13),
          ),
          subtitle: Text(
            local
                ? 'No server copy exists. Keep this file somewhere safe.'
                : 'A local JSON copy, separate from the server export',
          ),
          trailing: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.chevron_right_rounded, size: 18),
          onTap: _busy ? null : _backup,
        ),
        ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          leading: const Icon(Icons.restore_rounded, size: 20),
          title: Text(
            'Restore from backup',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontSize: 13),
          ),
          subtitle: const Text('Replaces the local replica with a backup file'),
          onTap: _busy ? null : _restore,
        ),
      ],
    );
  }
}
