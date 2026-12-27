import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/app_tokens.dart';
import '../session/session_controller.dart';
import '../session/session_models.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../../shared/widgets/app_floating_nav_bar.dart';
import 'app_routes.dart';

/// Describes a single primary destination in the adaptive navigation shell.
class ShellDestination {
  const ShellDestination({
    required this.branchIndex,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.tooltip,
  });

  final int branchIndex;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String tooltip;
}

/// Returns the visible primary destinations for [role] and [isIm] (strictly <= 5).
List<ShellDestination> destinationsForRole(
  UserRole role, {
  bool isIm = false,
}) {
  final base = <ShellDestination>[
    const ShellDestination(
      branchIndex: AppRoutes.branchSadhana,
      label: 'Sadhana',
      icon: Icons.self_improvement_outlined,
      selectedIcon: Icons.self_improvement,
      tooltip: 'Daily Sadhana tracking',
    ),
    const ShellDestination(
      branchIndex: AppRoutes.branchSeva,
      label: 'Seva',
      icon: Icons.volunteer_activism_outlined,
      selectedIcon: Icons.volunteer_activism,
      tooltip: 'Seva roster and requests',
    ),
    const ShellDestination(
      branchIndex: AppRoutes.branchLeaderboards,
      label: 'Ranks',
      icon: Icons.leaderboard_outlined,
      selectedIcon: Icons.leaderboard,
      tooltip: 'Leaderboards',
    ),
  ];

  if (role == UserRole.preacher) {
    base.add(
      const ShellDestination(
        branchIndex: AppRoutes.branchPreacher,
        label: 'Preacher',
        icon: Icons.groups_outlined,
        selectedIcon: Icons.groups,
        tooltip: 'Preacher monitoring and approvals',
      ),
    );
  } else if (isIm) {
    base.add(
      const ShellDestination(
        branchIndex: AppRoutes.branchIm,
        label: 'IM',
        icon: Icons.assignment_ind_outlined,
        selectedIcon: Icons.assignment_ind,
        tooltip: 'IM Seva management',
      ),
    );
  }

  base.add(
    const ShellDestination(
      branchIndex: AppRoutes.branchProfile,
      label: 'Profile',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      tooltip: 'Profile and settings',
    ),
  );

  return base;
}

/// Adaptive navigation shell:
/// - Compact (`< 600 dp`): Bottom `NavigationBar` (max 5 items).
/// - Medium (`600–840 dp`): Compact `NavigationRail`.
/// - Expanded (`> 840 dp`): Extended `NavigationRail`.
///
/// Pressing the Android back button on any non-home tab returns to `Sadhana`
/// instead of exiting the app unexpectedly.
class AdaptiveAppShell extends ConsumerWidget {
  const AdaptiveAppShell({
    super.key,
    required this.currentBranchIndex,
    required this.onSelectBranch,
    required this.onOpenNotifications,
    required this.child,
  });

  final int currentBranchIndex;
  final ValueChanged<int> onSelectBranch;
  final VoidCallback onOpenNotifications;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final destinations = destinationsForRole(
      user?.role ?? UserRole.devotee,
      isIm: user?.isIm ?? false,
    );

    final selectedIndex = destinations
        .indexWhere((d) => d.branchIndex == currentBranchIndex)
        .clamp(0, destinations.length - 1);
    final currentTitle = destinations[selectedIndex].label;

    final windowSize = context.windowSize;
    final useRail = windowSize != AppWindowSize.compact;
    final extendRail = windowSize == AppWindowSize.expanded;

    return PopScope(
      canPop: currentBranchIndex == AppRoutes.branchSadhana,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && currentBranchIndex != AppRoutes.branchSadhana) {
          onSelectBranch(AppRoutes.branchSadhana);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(currentTitle),
          actions: [
            _NotificationsActionButton(
              unreadCount: unreadCount,
              onPressed: onOpenNotifications,
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
        body: SafeArea(
          top: false,
          child: useRail
              ? Row(
                  children: [
                    NavigationRail(
                      extended: extendRail,
                      selectedIndex: selectedIndex,
                      labelType: extendRail
                          ? NavigationRailLabelType.none
                          : NavigationRailLabelType.all,
                      onDestinationSelected: (index) =>
                          onSelectBranch(destinations[index].branchIndex),
                      destinations: [
                        for (final dest in destinations)
                          NavigationRailDestination(
                            icon: Icon(dest.icon),
                            selectedIcon: Icon(dest.selectedIcon),
                            label: Text(dest.label),
                          ),
                      ],
                    ),
                    VerticalDivider(
                      color: context.colorScheme.outlineVariant,
                    ),
                    Expanded(child: child),
                  ],
                )
              : child,
        ),
        bottomNavigationBar: useRail
            ? null
            : AppFloatingNavBar(
                selectedIndex: selectedIndex,
                onSelected: (index) =>
                    onSelectBranch(destinations[index].branchIndex),
                items: [
                  for (final dest in destinations)
                    AppFloatingNavItem(
                      label: dest.label,
                      icon: dest.icon,
                      selectedIcon: dest.selectedIcon,
                      tooltip: dest.tooltip,
                    ),
                ],
              ),
      ),
    );
  }
}

class _NotificationsActionButton extends StatelessWidget {
  const _NotificationsActionButton({
    required this.unreadCount,
    required this.onPressed,
  });

  final int unreadCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final semanticLabel = unreadCount > 0
        ? 'Notifications, $unreadCount unread'
        : 'Notifications';

    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: IconButton(
        tooltip: semanticLabel,
        onPressed: onPressed,
        icon: Badge(
          isLabelVisible: unreadCount > 0,
          label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
          child: const Icon(Icons.notifications_outlined),
        ),
      ),
    );
  }
}
