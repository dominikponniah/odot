import 'package:material_ui/material_ui.dart';

import '../../app_state.dart';

/// The small AppBar status chip: offline, waiting, rejected, locked or synced.
class HomeSyncChip extends StatelessWidget {
  const HomeSyncChip({super.key, required this.state, required this.onTap});

  final AppState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        final (label, color) = switch (state) {
          _ when state.e2eeLocked.value => ('Locked', scheme.error),
          _ when state.syncError != null => (
            state.pending > 0
                ? 'Offline · ${state.pending} waiting'
                : 'Offline',
            scheme.error,
          ),
          _ when state.rejectedCount > 0 => (
            '${state.rejectedCount} rejected',
            scheme.error,
          ),
          _ when state.pending > 0 => (
            '${state.pending} waiting',
            scheme.tertiary,
          ),
          _ when state.lastSync == null => (
            'Syncing…',
            scheme.onSurfaceVariant,
          ),
          _ => ('Synced ${_relative(state.lastSync!)}', scheme.primary),
        };
        return Semantics(
          button: true,
          label: 'Sync status: $label',
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Container(
              height: 32,
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              constraints: const BoxConstraints(maxWidth: 150),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static String _relative(DateTime when) {
    final delta = DateTime.now().difference(when);
    if (delta.inSeconds < 45) return 'now';
    if (delta.inMinutes < 60) return '${delta.inMinutes}m';
    if (delta.inHours < 24) return '${delta.inHours}h';
    return '${delta.inDays}d';
  }
}
