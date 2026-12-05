import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app_state.dart';

/// What the sync icon and its sheet say about the replica right now.
class SyncStatus {
  const SyncStatus(this.label, this.icon, this.color, {this.badge = 0});

  final String label;
  final IconData icon;

  /// Null means the icon keeps the app bar's own colour (the all-clear case).
  final Color? color;

  /// A count shown on the icon: changes waiting or rejected.
  final int badge;

  static SyncStatus of(AppState state, ColorScheme scheme) {
    if (state.e2eeLocked.value) {
      return SyncStatus('Locked', Icons.lock_outline_rounded, scheme.error);
    }
    if (state.syncError != null) {
      return SyncStatus(
        state.pending > 0 ? 'Offline · ${state.pending} waiting' : 'Offline',
        Icons.cloud_off_rounded,
        scheme.error,
        badge: state.pending,
      );
    }
    if (state.rejectedCount > 0) {
      return SyncStatus(
        '${state.rejectedCount} rejected',
        Icons.sync_problem_rounded,
        scheme.error,
        badge: state.rejectedCount,
      );
    }
    if (state.pending > 0) {
      return SyncStatus(
        '${state.pending} waiting',
        Icons.cloud_upload_outlined,
        scheme.tertiary,
        badge: state.pending,
      );
    }
    if (state.lastSync == null) {
      return SyncStatus(
        'Syncing…',
        Icons.sync_rounded,
        scheme.onSurfaceVariant,
      );
    }
    return SyncStatus(
      'Synced ${relativeAgo(state.lastSync!)}',
      Icons.cloud_done_outlined,
      null,
    );
  }
}

/// "just now", "5 min ago", "3 h ago", "2 d ago".
String relativeAgo(DateTime when) {
  final delta = DateTime.now().difference(when);
  if (delta.inSeconds < 45) return 'just now';
  if (delta.inMinutes < 60) return '${delta.inMinutes} min ago';
  if (delta.inHours < 24) return '${delta.inHours} h ago';
  return '${delta.inDays} d ago';
}

/// One app-bar icon for everything sync: it shows the state (spinner, offline,
/// rejected, waiting, all clear) and opens the sync sheet. It replaces the
/// status pill and the refresh button, which together squeezed the title.
class HomeSyncButton extends StatelessWidget {
  const HomeSyncButton({
    super.key,
    required this.state,
    required this.onTap,
    this.syncing = false,
  });

  final AppState state;
  final VoidCallback onTap;

  /// The screen is running a sync it started itself.
  final bool syncing;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        final status = SyncStatus.of(state, scheme);
        final busy = syncing || state.isSyncing;
        return SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            tooltip: 'Sync · ${status.label}',
            onPressed: onTap,
            icon: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Badge(
                    isLabelVisible: status.badge > 0,
                    backgroundColor: status.color,
                    label: Text('${status.badge}'),
                    child: Icon(status.icon, color: status.color),
                  ),
          ),
        );
      },
    );
  }
}

/// The sync sheet: status, what is waiting, what the server refused (with a way
/// to ignore it) and a Sync now button.
Future<void> showSyncSheet(
  BuildContext context, {
  required AppState state,
  required Future<void> Function() onSyncNow,
  bool syncing = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          final status = SyncStatus.of(state, scheme);
          final busy = syncing || state.isSyncing;
          return ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              Row(
                children: [
                  Icon(
                    status.icon,
                    color: status.color ?? scheme.primary,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(status.label, style: theme.textTheme.titleLarge),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.cloud_queue_rounded),
                title: const Text('Waiting to upload'),
                trailing: Text('${state.pending}'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.schedule_rounded),
                title: const Text('Last sync'),
                trailing: Text(
                  state.lastSync == null ? 'Never' : relativeAgo(state.lastSync!),
                ),
              ),
              if (state.rejectedCount > 0)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  isThreeLine: true,
                  leading: Icon(
                    Icons.report_gmailerrorred_rounded,
                    color: scheme.error,
                  ),
                  title: Text(
                    '${state.rejectedCount} rejected '
                    '${state.rejectedCount == 1 ? 'change' : 'changes'}',
                  ),
                  subtitle: Text(
                    [
                      ?state.latestRejectedReason,
                      'The server refused these edits. Ignoring only clears '
                          'this warning; your data is not changed.',
                    ].join('\n'),
                  ),
                  trailing: TextButton(
                    onPressed: () => unawaited(state.dismissRejected()),
                    child: const Text('Ignore'),
                  ),
                ),
              if (state.quarantineCount > 0)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: const Text('Quarantined ops'),
                  subtitle: const Text(
                    'Kept locally for diagnosis; never uploaded.',
                  ),
                  trailing: Text('${state.quarantineCount}'),
                ),
              if (state.syncError != null) ...[
                const SizedBox(height: 8),
                Text(state.syncError!, style: TextStyle(color: scheme.error)),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: busy
                    ? null
                    : () {
                        Navigator.of(sheetContext).pop();
                        unawaited(onSyncNow());
                      },
                icon: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync_rounded),
                label: Text(busy ? 'Syncing…' : 'Sync now'),
              ),
            ],
          );
        },
      ),
    ),
  );
}
