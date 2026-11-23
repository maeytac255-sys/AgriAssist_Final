import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'screens/dashboard_screen.dart';
import 'screens/feature_screens.dart';
import 'screens/identify_screen.dart';
import 'screens/login_screen.dart';
import 'screens/public_home_screen.dart';
import 'screens/register_screen.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';
import 'widgets/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AgriAssistApp());
}

class AgriAssistApp extends StatefulWidget {
  const AgriAssistApp({super.key});

  @override
  State<AgriAssistApp> createState() => _AgriAssistAppState();
}

class _AgriAssistAppState extends State<AgriAssistApp> {
  late final AuthService _authService;

  @override
  void initState() {
    super.initState();
    _authService = AuthService();
    _authService.restore();
  }

  @override
  Widget build(BuildContext context) {
    final router = GoRouter(
      initialLocation: '/',
      redirect: (context, state) {
        final location = state.matchedLocation;
        final loggedIn = _authService.isLoggedIn;
        final protectedPaths = {
          '/dashboard',
          '/identify',
          '/tips',
          '/community',
          '/alerts',
          '/history',
          '/profile',
          '/settings',
          '/admin',
        };
        if ((location == '/login' || location == '/register') && loggedIn) {
          return '/dashboard';
        }
        if ((protectedPaths.contains(location) ||
                location.startsWith('/admin')) &&
            !loggedIn) {
          return '/login';
        }
        if (location.startsWith('/admin') &&
            loggedIn &&
            _authService.user?.isAdmin != true) {
          return '/dashboard';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const PublicHomeScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => AppShell(child: const DashboardScreen()),
        ),
        GoRoute(
          path: '/identify',
          builder: (context, state) => AppShell(child: const IdentifyScreen()),
        ),
        GoRoute(
          path: '/library',
          builder: (context, state) => AppShell(child: const LibraryScreen()),
        ),
        GoRoute(
          path: '/tips',
          builder: (context, state) => AppShell(child: const TipsScreen()),
        ),
        GoRoute(
          path: '/community',
          builder: (context, state) => AppShell(child: const CommunityScreen()),
        ),
        GoRoute(
          path: '/alerts',
          builder: (context, state) => AppShell(child: const AlertsScreen()),
        ),
        GoRoute(
          path: '/history',
          builder: (context, state) => AppShell(child: const HistoryScreen()),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => AppShell(child: const SettingsScreen()),
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) => AppShell(child: const SettingsScreen()),
        ),
        GoRoute(
          path: '/admin',
          builder: (context, state) => AppShell(child: const AdminScreen()),
        ),
        GoRoute(
          path: '/admin/users',
          builder: (context, state) =>
              AppShell(child: const AdminScreen(initialUsers: true)),
        ),
      ],
    );

    return ChangeNotifierProvider<AuthService>.value(
      value: _authService,
      child: MaterialApp.router(
        title: 'AgriAssist',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: router,
      ),
    );
  }
}
