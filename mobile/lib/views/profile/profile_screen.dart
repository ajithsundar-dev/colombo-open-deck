// Layer:   View
// Purpose: Profile: my notes, sync status, server address, sign out.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_config.dart';
import '../../repositories/stop_repository.dart';
import '../../services/sync_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/profile_viewmodel.dart';
import '../../viewmodels/stops_viewmodel.dart';
import '../../widgets/state_views.dart';
import '../../widgets/sync_status_badge.dart';
import '../reviews/my_notes_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editServer(BuildContext context) async {
    final vm = context.read<ProfileViewModel>();
    final controller = TextEditingController(text: vm.apiBaseUrl);
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Server address'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              helperText: 'Live: ${AppConfig.liveApiBaseUrl}\nLocal (emulator): ${AppConfig.localEmulatorApiBaseUrl}',
              helperMaxLines: 3,
            ),
            validator: ProfileViewModel.validateUrl,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(c, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      await vm.setApiBaseUrl(controller.text);
      if (context.mounted) showSnack(context, 'Server address updated. Pull to refresh on each tab.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final profile = context.watch<ProfileViewModel>();
    final sync = context.watch<SyncService>();
    final stops = context.read<StopRepository>();
    final user = auth.user;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        children: [
          const SizedBox(height: 16),
          Center(
            child: CircleAvatar(
              radius: 40,
              child: Text(
                (user?.displayName.isNotEmpty ?? false) ? user!.displayName[0].toUpperCase() : '?',
                style: theme.textTheme.headlineMedium,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(child: Text(user?.displayName ?? '', style: theme.textTheme.titleLarge)),
          Center(child: Text(user?.email ?? '', style: theme.textTheme.bodyMedium)),
          const SizedBox(height: 24),
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: const Text('My notes & reviews'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              final stopsVm = context.read<StopsViewModel>();
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => MyNotesScreen(stops: stopsVm)));
            },
          ),
          ListTile(
            leading: const Icon(Icons.bookmark_outline),
            title: const Text('Saved stops'),
            subtitle: Text('${stops.savedStops.length} available offline'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.sync),
            title: const Text('Offline sync'),
            subtitle: Text(
              sync.pendingCount == 0
                  ? 'Everything is up to date'
                  : '${sync.pendingCount} change${sync.pendingCount == 1 ? '' : 's'} waiting to upload',
            ),
            trailing: const SyncStatusBadge(),
          ),
          ListTile(
            leading: const Icon(Icons.dns_outlined),
            title: const Text('Server address'),
            subtitle: Text(profile.apiBaseUrl, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => _editServer(context),
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.logout, color: theme.colorScheme.error),
            title: Text('Sign out', style: TextStyle(color: theme.colorScheme.error)),
            onTap: () async {
              final pending = sync.pendingCount;
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Sign out?'),
                  content: Text(
                    pending > 0
                        ? '$pending offline change${pending == 1 ? ' has' : 's have'} not synced yet and will be lost.'
                        : 'Your tickets will be removed from this device until you sign in again.',
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                    FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sign out')),
                  ],
                ),
              );
              if (ok == true) await auth.signOut();
            },
          ),
          const SizedBox(height: 24),
          Center(child: Text('Colombo Open Deck v1.0.0', style: theme.textTheme.bodySmall)),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
