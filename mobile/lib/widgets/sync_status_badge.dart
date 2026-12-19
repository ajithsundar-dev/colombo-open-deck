// Layer:   Custom widget
// Purpose: SyncStatusBadge: online/offline/pending-sync chip.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/sync_service.dart';

/// Small chip showing online/offline state and how many changes are waiting to sync.
/// Tap to sync now.
class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncService>();
    final scheme = Theme.of(context).colorScheme;

    final (IconData icon, String label, Color colour) = switch (sync.status) {
      SyncStatus.synced => (Icons.cloud_done_outlined, 'Synced', Colors.green.shade700),
      SyncStatus.pending => (Icons.cloud_upload_outlined, '${sync.pendingCount} to sync', Colors.amber.shade800),
      SyncStatus.syncing => (Icons.sync, 'Syncing…', scheme.primary),
      SyncStatus.offline => (
        Icons.cloud_off_outlined,
        sync.pendingCount > 0 ? 'Offline · ${sync.pendingCount} queued' : 'Offline',
        scheme.outline,
      ),
      SyncStatus.error => (Icons.sync_problem, 'Sync paused', scheme.error),
    };

    return Tooltip(
      message:
          sync.lastError ??
          (sync.lastSyncedAt == null
              ? label
              : 'Last synced ${TimeOfDay.fromDateTime(sync.lastSyncedAt!).format(context)}'),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: sync.isOnline ? sync.sync : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: colour.withValues(alpha: 0.12),
            border: Border.all(color: colour.withValues(alpha: 0.5)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              sync.isSyncing
                  ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: colour))
                  : Icon(icon, size: 16, color: colour),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(color: colour, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
