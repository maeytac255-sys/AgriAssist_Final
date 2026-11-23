import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'brand_logo.dart';

class NavItem {
  const NavItem(this.label, this.path, this.icon);
  final String label;
  final String path;
  final IconData icon;
}

const appNavItems = <NavItem>[
  NavItem('Dashboard', '/dashboard', Icons.dashboard_outlined),
  NavItem('Pest Identification', '/identify', Icons.camera_alt_outlined),
  NavItem('Pest Library', '/library', Icons.menu_book_outlined),
  NavItem('Community Support', '/community', Icons.groups_outlined),
  NavItem('Agricultural Tips', '/tips', Icons.lightbulb_outline),
  NavItem('Pest Alerts', '/alerts', Icons.notifications_outlined),
  NavItem('My History', '/history', Icons.history),
  NavItem('Settings', '/settings', Icons.settings_outlined),
];

class AppNavigation extends StatelessWidget {
  const AppNavigation({super.key, this.onNavigate});

  final VoidCallback? onNavigate;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final location = GoRouterState.of(context).uri.path;
    final user = auth.user;
    final avatarPath = user?.avatarUrl?.trim();
    final resolvedAvatarUrl = avatarPath == null || avatarPath.isEmpty
        ? null
        : auth.api.resolveUrl(avatarPath);
    final avatarUri = resolvedAvatarUrl == null
        ? null
        : Uri.tryParse(resolvedAvatarUrl);
    final profileAvatar =
        avatarUri != null &&
            (avatarUri.scheme == 'http' || avatarUri.scheme == 'https') &&
            avatarUri.hasAuthority &&
            avatarUri.host.isNotEmpty
        ? Image.network(
            avatarUri.toString(),
            fit: BoxFit.cover,
            loadingBuilder: (_, child, progress) => progress == null
                ? child
                : const SafeAssetImage('assets/images/farmer_profile.png'),
            errorBuilder: (_, _, _) =>
                const SafeAssetImage('assets/images/farmer_profile.png'),
          )
        : const SafeAssetImage('assets/images/farmer_profile.png');
    return ColoredBox(
      color: AppColors.sidebar,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: BrandLogo(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.activeNav,
                    child: ClipOval(
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: profileAvatar,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName ??
                              (auth.ready ? '' : 'Loading profile...'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          user?.userType ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  for (final item in appNavItems)
                    _NavTile(
                      item: item,
                      selected:
                          location == item.path ||
                          (item.path == '/settings' && location == '/profile'),
                      onTap: () {
                        onNavigate?.call();
                        context.go(item.path);
                      },
                    ),
                  if (user?.isAdmin == true)
                    _NavTile(
                      item: const NavItem(
                        'Admin',
                        '/admin',
                        Icons.admin_panel_settings_outlined,
                      ),
                      selected: location == '/admin',
                      onTap: () {
                        onNavigate?.call();
                        context.go('/admin');
                      },
                    ),
                  if (user?.isAdmin == true)
                    _NavTile(
                      item: const NavItem(
                        'User Management',
                        '/admin/users',
                        Icons.manage_accounts_outlined,
                      ),
                      selected: location == '/admin/users',
                      onTap: () {
                        onNavigate?.call();
                        context.go('/admin/users');
                      },
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    await auth.logout();
                    if (context.mounted) context.go('/');
                  },
                  child: ListTile(
                    leading: const Icon(Icons.logout, color: AppColors.danger),
                    title: const Text(
                      'Logout',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });
  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: selected ? AppColors.activeNav : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: ListTile(
            leading: Icon(item.icon, color: AppColors.forest),
            title: Text(
              item.label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}
