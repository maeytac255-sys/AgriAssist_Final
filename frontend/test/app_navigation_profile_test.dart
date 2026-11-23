import 'package:agriassist/models/models.dart';
import 'package:agriassist/services/api_client.dart';
import 'package:agriassist/services/auth_service.dart';
import 'package:agriassist/widgets/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('sidebar follows profile changes and clears on logout', (
    tester,
  ) async {
    final auth = AuthService(
      api: ApiClient(baseUrl: 'https://api.agriassist.test'),
    );
    auth.replaceUser(
      const AppUser(
        id: 1,
        fullName: 'Juan Dela Cruz',
        username: 'juan',
        email: 'juan@example.test',
        userType: 'Farmer',
        location: 'Philippines',
        avatarUrl: '/uploads/juan.png',
      ),
    );
    final router = _router();
    addTearDown(router.dispose);

    await tester.pumpWidget(_app(auth, router));
    await tester.pump();

    expect(find.text('Juan Dela Cruz'), findsOneWidget);
    expect(find.text('Farmer'), findsOneWidget);
    final firstAvatar = find.byWidgetPredicate(
      (widget) => _hasNetworkImage(
        widget,
        'https://api.agriassist.test/uploads/juan.png',
      ),
    );
    expect(firstAvatar, findsOneWidget);
    expect(tester.widget<Image>(firstAvatar).loadingBuilder, isNotNull);
    expect(tester.widget<Image>(firstAvatar).errorBuilder, isNotNull);

    auth.replaceUser(
      const AppUser(
        id: 2,
        fullName: 'Amina Santos',
        username: 'amina',
        email: 'amina@example.test',
        userType: 'Administrator',
        location: 'Philippines',
        avatarUrl: '/uploads/amina.png',
      ),
    );
    await tester.pump();

    expect(find.text('Amina Santos'), findsOneWidget);
    expect(find.text('Administrator'), findsOneWidget);
    expect(find.text('Juan Dela Cruz'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => _hasNetworkImage(
          widget,
          'https://api.agriassist.test/uploads/amina.png',
        ),
      ),
      findsOneWidget,
    );

    await auth.logout();
    await tester.pump();

    expect(find.text('Amina Santos'), findsNothing);
    expect(find.text('Administrator'), findsNothing);
    expect(_findDefaultAvatar(), findsOneWidget);
  });

  testWidgets('sidebar uses the default avatar for an invalid image URL', (
    tester,
  ) async {
    final auth = AuthService(api: ApiClient());
    auth.replaceUser(
      const AppUser(
        id: 3,
        fullName: 'Mila Reyes',
        username: 'mila',
        email: 'mila@example.test',
        userType: 'Community Member',
        location: 'Philippines',
        avatarUrl: 'http://[',
      ),
    );
    final router = _router();
    addTearDown(router.dispose);

    await tester.pumpWidget(_app(auth, router));
    await tester.pump();

    expect(find.text('Mila Reyes'), findsOneWidget);
    expect(find.text('Community Member'), findsOneWidget);
    expect(_findDefaultAvatar(), findsOneWidget);
  });
}

GoRouter _router() => GoRouter(
  initialLocation: '/dashboard',
  routes: [
    GoRoute(
      path: '/dashboard',
      builder: (_, _) =>
          const SizedBox(width: 268, height: 700, child: AppNavigation()),
    ),
  ],
);

Widget _app(AuthService auth, GoRouter router) => ChangeNotifierProvider.value(
  value: auth,
  child: MaterialApp.router(routerConfig: router),
);

bool _hasNetworkImage(Widget widget, String url) {
  if (widget is! Image) return false;
  final imageProvider = widget.image;
  return imageProvider is NetworkImage && imageProvider.url == url;
}

Finder _findDefaultAvatar() => find.byWidgetPredicate((widget) {
  if (widget is! Image) return false;
  final imageProvider = widget.image;
  return imageProvider is AssetImage &&
      imageProvider.assetName == 'assets/images/farmer_profile.png';
});
