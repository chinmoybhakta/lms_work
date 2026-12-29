import 'package:go_router/go_router.dart';
import 'package:flutter/foundation.dart';
import 'package:learn_relay/core/routes/route_name.dart';
import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:material_ui/material_ui.dart';

class SyncPage extends StatelessWidget {
  final LearningController vm;
  const SyncPage(this.vm, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: vm,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Learning & sync')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Panel(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: mint,
                      child: Text(
                        vm.name.isEmpty ? 'S' : vm.name[0].toUpperCase(),
                        style: const TextStyle(
                          color: green,
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vm.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            s(vm.user ?? {}, 'email'),
                            style: const TextStyle(color: muted),
                          ),
                          if (vm.demo)
                            const Text(
                              'Demo account • sample content',
                              style: TextStyle(
                                color: green,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          vm.online
                              ? Icons.cloud_done_outlined
                              : Icons.cloud_off_outlined,
                          color: green,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            vm.syncing
                                ? 'Syncing…'
                                : vm.online
                                ? 'Connected'
                                : 'Offline',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${vm.pending} pending changes • ${vm.blocked.length} need attention',
                      style: const TextStyle(color: muted),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      vm.lastSyncAt == null
                          ? 'Not synced yet'
                          : 'Last sync: ${DateTime.tryParse(vm.lastSyncAt!)?.toLocal().toString().substring(0, 16) ?? vm.lastSyncAt}',
                      style: const TextStyle(fontSize: 12, color: muted),
                    ),
                    if (vm.error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        vm.error!,
                        style: const TextStyle(color: Colors.deepOrange),
                      ),
                      if ((vm.requestId ?? '').isNotEmpty)
                        SelectableText(
                          'Request: ${vm.requestId}',
                          style: const TextStyle(fontSize: 11, color: muted),
                        ),
                    ],
                    const SizedBox(height: 13),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed:
                            vm.syncing || vm.forcedOffline || vm.sessionExpired
                            ? null
                            : () => vm.sync(manual: true),
                        icon: const Icon(Icons.sync),
                        label: const Text('Sync now'),
                      ),
                    ),
                  ],
                ),
              ),
              if (!vm.demo) ...[
                const SizedBox(height: 14),
                _SessionManagement(vm),
              ],
              if (vm.sessionExpired) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    final controller = TextEditingController();
                    final password = await showDialog<String>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Reconnect your account'),
                        content: TextField(
                          controller: controller,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Password',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () =>
                                Navigator.pop(ctx, controller.text),
                            child: const Text('Sign in'),
                          ),
                        ],
                      ),
                    );
                    controller.dispose();
                    if (password != null &&
                        password.isNotEmpty &&
                        context.mounted) {
                      await report(context, () => vm.reauthenticate(password));
                    }
                  },
                  icon: const Icon(Icons.login),
                  label: const Text('Sign in again'),
                ),
              ],
              if (vm.demo) ...[
                const SizedBox(height: 13),
                Panel(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: vm.forcedOffline,
                    onChanged: vm.simulateOffline,
                    title: const Text('Simulate offline'),
                    subtitle: const Text(
                      'Test interrupted learning without internet.',
                    ),
                    secondary: const Icon(Icons.wifi_off, color: green),
                  ),
                ),
              ],
              if (vm.blocked.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'Changes needing attention',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                ...vm.blocked.map(
                  (m) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s(m, 'type'),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            s(
                              obj(m['failure']),
                              'message',
                              'This change could not be applied.',
                            ),
                          ),
                          if (s(m, 'type').startsWith('note.')) ...[
                            const SizedBox(height: 7),
                            SelectableText(s(obj(m['data']), 'body')),
                            if (obj(m['serverRecord']).isNotEmpty)
                              Text(
                                'Server version: ${s(obj(m['serverRecord']), 'body')}',
                              ),
                          ],
                          Row(
                            children: [
                              TextButton(
                                onPressed: () =>
                                    vm.resolveBlocked(s(m, 'mutationId')),
                                child: const Text('Discard local'),
                              ),
                              const Spacer(),
                              FilledButton(
                                onPressed: () => vm.resolveBlocked(
                                  s(m, 'mutationId'),
                                  retry: true,
                                ),
                                child: const Text('Retry local'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              if (kDebugMode &&
                  const bool.fromEnvironment(
                    'API_LOG',
                    defaultValue: true,
                  )) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => context.pushNamed(RouteName.network),
                  icon: const Icon(Icons.bug_report_outlined),
                  label: const Text('Network diagnostics'),
                ),
              ],
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () async {
                  final yes = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Sign out?'),
                      content: Text(
                        vm.pending + vm.blocked.length > 0
                            ? 'There are unsynced changes. Signing out will remove this device’s saved data and those changes may be lost.'
                            : 'Your downloaded materials and saved account data will be removed from this device.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Stay'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Sign out'),
                        ),
                      ],
                    ),
                  );
                  if (yes == true && context.mounted) {
                    await report(context, vm.logout);
                  }
                },
                icon: const Icon(Icons.logout),
                label: const Text('Sign out'),
              ),
              if (!vm.demo) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: vm.signing
                      ? null
                      : () => _confirmLogoutAll(context, vm),
                  icon: const Icon(Icons.devices_outlined),
                  label: const Text('Sign out all devices'),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> _confirmLogoutAll(
    BuildContext context,
    LearningController vm,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out all devices?'),
        content: const Text(
          'This will end every active session, including this device. '
          'This device’s saved data and unsynced changes will also be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out all'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await report(context, vm.logoutAll);
    }
  }
}

class _SessionManagement extends StatefulWidget {
  const _SessionManagement(this.vm);
  final LearningController vm;

  @override
  State<_SessionManagement> createState() => _SessionManagementState();
}

class _SessionManagementState extends State<_SessionManagement> {
  late Future<List<J>> _sessions;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _sessions = widget.vm.sessions();
  }

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Signed-in devices',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'Refresh sessions',
              onPressed: () => setState(_reload),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        FutureBuilder<List<J>>(
          future: _sessions,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    snapshot.error.toString(),
                    style: const TextStyle(color: Colors.deepOrange),
                  ),
                  TextButton(
                    onPressed: () => setState(_reload),
                    child: const Text('Try again'),
                  ),
                ],
              );
            }
            final sessions = snapshot.data ?? [];
            if (sessions.isEmpty) {
              return const Text('No active sessions were returned.');
            }
            return Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${sessions.length} active session${sessions.length == 1 ? '' : 's'}',
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 8),
                for (final session in sessions)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      session['isCurrent'] == true
                          ? Icons.phonelink_lock
                          : Icons.devices,
                      color: green,
                    ),
                    title: Text(
                      '${s(session, 'deviceName', 'Unknown device')}${session['isCurrent'] == true ? ' • This device' : ''}',
                    ),
                    subtitle: Text(
                      'Last active ${_formatDate(s(session, 'lastUsedAt'))}'
                      '\nExpires ${_formatDate(s(session, 'expiresAt'))}',
                    ),
                    isThreeLine: true,
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );

  String _formatDate(String value) {
    final parsed = DateTime.tryParse(value);
    return parsed == null ? 'unknown' : parsed.toLocal().toString();
  }
}
