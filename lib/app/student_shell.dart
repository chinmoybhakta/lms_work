import 'package:material_ui/material_ui.dart';
import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:learn_relay/core/routes/route_name.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:learn_relay/features/learning/riverpod/learning_provider.dart';

/// Layout shell: indexed branch navigation is owned by GoRouter.
class StudentShell extends ConsumerWidget {
  const StudentShell(this.navigationShell, {super.key});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.watch(learningControllerProvider);
    final index = navigationShell.currentIndex;
    void tab(int v) => navigationShell.goBranch(v, initialLocation: v == index);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final status = vm.syncing
        ? 'Syncing'
        : vm.pending > 0
            ? '${vm.pending} pending'
            : vm.online
                ? 'All synced'
                : 'Offline';
    final dest = [
      const NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home_rounded),
        label: 'Today',
      ),
      const NavigationDestination(
        icon: Icon(Icons.school_outlined),
        selectedIcon: Icon(Icons.school_rounded),
        label: 'Learning',
      ),
      const NavigationDestination(
        icon: Icon(Icons.download_for_offline_outlined),
        selectedIcon: Icon(Icons.download_for_offline),
        label: 'Offline',
      ),
      const NavigationDestination(
        icon: Icon(Icons.edit_note_rounded),
        selectedIcon: Icon(Icons.note_alt_rounded),
        label: 'Notes',
      ),
    ];
    final content = SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 13, 20, 8),
            child: Row(
              children: [
                const Expanded(
                    child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Logo()))),
                if (vm.demo)
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Tag('Demo', color: muted, background: Colors.white),
                  ),
                InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => context.pushNamed(RouteName.settings),
                  child: CircleAvatar(
                    backgroundColor: mint,
                    radius: 21,
                    child: Text(
                      vm.name.isEmpty ? 'S' : vm.name[0].toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: green,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 5, 20, 4),
            child: Material(
              color: vm.online ? mint : const Color(0xFFFFE9C7),
              borderRadius: BorderRadius.circular(13),
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: () => context.pushNamed(RouteName.settings),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        vm.syncing
                            ? Icons.sync
                            : vm.online
                                ? Icons.cloud_done_outlined
                                : Icons.cloud_off_outlined,
                        size: 18,
                        color: vm.online ? green : const Color(0xFF985D1C),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          vm.storageError ??
                              (vm.blocked.isNotEmpty
                                  ? '${vm.blocked.length} changes need attention'
                                  : !vm.online
                                      ? 'Offline  •  Saved lessons still work'
                                      : vm.pending > 0
                                          ? 'Saved locally  •  ${vm.pending} pending'
                                          : vm.demo
                                              ? 'Demo mode  •  Try offline in settings'
                                              : 'Online  •  Learning data ready'),
                          style: TextStyle(
                            color: vm.online ? green : const Color(0xFF985D1C),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                        ),
                      ),
                      if (vm.syncing)
                        const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: green,
                          size: 20,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (vm.error != null && !vm.demo)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 5, 20, 0),
              child: Panel(
                color: const Color(0xFFFFE8DE),
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        vm.error!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF9C3926),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => vm.sync(manual: true),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(child: navigationShell),
        ],
      ),
    );
    return Scaffold(
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: tab,
                  backgroundColor: Colors.white,
                  extended: true,
                  minExtendedWidth: 190,
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Logo(),
                  ),
                  trailing: Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: TextButton.icon(
                      onPressed: () => context.pushNamed(RouteName.settings),
                      icon: const Icon(Icons.cloud_sync_outlined),
                      label: Text(status),
                    ),
                  ),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home_rounded),
                      label: Text('Today'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.school_outlined),
                      label: Text('Learning'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.download_outlined),
                      label: Text('Offline'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.edit_note),
                      label: Text('Notes'),
                    ),
                  ],
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: content,
                    ),
                  ),
                ),
              ],
            )
          : content,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: index,
              onDestinationSelected: tab,
              destinations: dest,
            ),
    );
  }
}
