import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_navigation.dart';
import 'brand_logo.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 980;
        if (wide) {
          return Scaffold(
            backgroundColor: AppColors.mintSoft,
            body: Row(
              children: [
                const SizedBox(width: 268, child: AppNavigation()),
                Expanded(child: child),
              ],
            ),
          );
        }
        return Scaffold(
          backgroundColor: AppColors.mintSoft,
          appBar: AppBar(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.forest,
            title: const BrandLogo(compact: true),
            elevation: 0,
          ),
          drawer: const Drawer(child: AppNavigation()),
          body: child,
        );
      },
    );
  }
}

class PageScaffold extends StatelessWidget {
  const PageScaffold({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
    this.icon = Icons.eco_outlined,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.mintSoft,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                  ),
                  Icon(icon, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                    ),
                  ),
                  ...actions,
                ],
              ),
              const SizedBox(height: 12),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
