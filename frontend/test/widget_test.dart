import 'package:agriassist/main.dart';
import 'package:agriassist/screens/login_screen.dart';
import 'package:agriassist/screens/register_screen.dart';
import 'package:agriassist/services/api_client.dart';
import 'package:agriassist/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class _FakeApiClient extends ApiClient {
  @override
  Future<Map<String, dynamic>> register(Map<String, dynamic> payload) async {
    return <String, dynamic>{
      'message': 'Account created',
      'user': <String, dynamic>{
        'id': 1,
        'full_name': payload['full_name'],
        'username': payload['username'],
        'email': payload['email'],
        'user_type': payload['user_type'],
        'location': payload['location'],
      },
    };
  }

  @override
  Future<Map<String, dynamic>> login(String username, String password) async {
    return <String, dynamic>{
      'access_token': 'fake-token',
      'token_type': 'bearer',
      'user': <String, dynamic>{
        'id': 1,
        'full_name': 'Test User',
        'username': username,
        'email': 'test@example.com',
        'user_type': 'Farmer',
        'location': 'Philippines',
      },
    };
  }
}

void main() {
  testWidgets('AgriAssist app starts', (WidgetTester tester) async {
    await tester.pumpWidget(const AgriAssistApp());

    expect(find.textContaining('AgriAssist: A Machine Learning-Based'), findsOneWidget);
  });

  testWidgets('Login form accepts input and submits', (WidgetTester tester) async {
    final auth = AuthService(api: _FakeApiClient());
    final router = GoRouter(
      initialLocation: '/login',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold(body: SizedBox())),
        GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
        GoRoute(path: '/dashboard', builder: (_, _) => const Scaffold(body: Text('Dashboard'))),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthService>.value(
        value: auth,
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'testfarmer');
    await tester.enterText(find.byType(TextFormField).at(1), 'StrongPass123');
    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();

    expect(auth.user?.username, 'testfarmer');
  });

  testWidgets('Register form accepts input', (WidgetTester tester) async {
    final auth = AuthService(api: _FakeApiClient());
    final router = GoRouter(
      initialLocation: '/register',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold(body: SizedBox())),
        GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
        GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthService>.value(
        value: auth,
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    final fields = tester.widgetList<TextFormField>(find.byType(TextFormField)).toList();
    expect(fields.length, 6);

    await tester.enterText(find.byType(TextFormField).at(0), 'Test Farmer');
    await tester.enterText(find.byType(TextFormField).at(1), 'testnewfarmer');
    await tester.enterText(find.byType(TextFormField).at(2), 'testnewfarmer@example.com');
    await tester.enterText(find.byType(TextFormField).at(3), 'StrongPass123');
    await tester.enterText(find.byType(TextFormField).at(4), 'StrongPass123');
    await tester.enterText(find.byType(TextFormField).at(5), 'Philippines');

    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
  });
}