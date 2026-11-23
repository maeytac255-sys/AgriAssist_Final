import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';

import 'brand_logo.dart';

class PublicNav extends StatelessWidget {
  const PublicNav({super.key, this.onAbout});

  final VoidCallback? onAbout;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 900;

        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 16 : 22,
            vertical: compact ? 8 : 10,
          ),
          decoration: BoxDecoration(
            color: AppColors.forestDeep.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(
            children: [
              const BrandLogo(light: true, compact: true),
              if (!compact) ...[
                const Spacer(),
                _link(context, 'Home', '/'),
                _link(context, 'Identify', '/identify'),
                _link(context, 'Library', '/library'),
                _link(context, 'Tips', '/tips'),
                _link(context, 'Community', '/community'),
                TextButton(
                  onPressed: onAbout,
                  child: const Text(
                    'About',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => context.go('/login'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white70),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Login'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => context.go('/register'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Register'),
                ),
              ] else ...[
                const Spacer(),
                PopupMenuButton<String>(
                  tooltip: 'Open navigation menu',
                  icon: const Icon(Icons.menu, color: Colors.white),
                  onSelected: (value) {
                    if (value == 'about') {
                      onAbout?.call();
                    } else {
                      context.go(value);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: '/', child: Text('Home')),
                    PopupMenuItem(value: '/identify', child: Text('Identify')),
                    PopupMenuItem(value: '/library', child: Text('Library')),
                    PopupMenuItem(value: '/tips', child: Text('Tips')),
                    PopupMenuItem(
                      value: '/community',
                      child: Text('Community'),
                    ),
                    PopupMenuItem(value: 'about', child: Text('About')),
                    PopupMenuItem(value: '/login', child: Text('Login')),
                    PopupMenuItem(value: '/register', child: Text('Register')),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _link(BuildContext context, String label, String path) {
    final active = GoRouterState.of(context).uri.path == path;

    return TextButton(
      onPressed: () => context.go(path),

      child: Column(
        mainAxisSize: MainAxisSize.min,

        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),

          Container(
            height: 2,

            width: 28,

            margin: const EdgeInsets.only(top: 4),

            color: active ? Colors.white : Colors.transparent,
          ),
        ],
      ),
    );
  }
}
