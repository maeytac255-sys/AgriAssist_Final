import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'api_client.dart';

class AuthService extends ChangeNotifier {
  AuthService({ApiClient? api}) : api = api ?? ApiClient();

  final ApiClient api;
  AppUser? user;
  bool ready = false;
  String? lastError;

  bool get isLoggedIn => user != null && (api.token ?? '').isNotEmpty;

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    api.token = prefs.getString('agriassist_token');
    if (api.token != null && api.token!.isNotEmpty) {
      try {
        user = await api.me();
      } catch (_) {
        await logout(notify: false);
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> login(String username, String password) async {
    lastError = null;
    final body = await api.login(username, password);
    api.token = body['access_token'] as String?;
    user = AppUser.fromJson(Map<String, dynamic>.from(body['user'] as Map));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('agriassist_token', api.token ?? '');
    notifyListeners();
  }

  Future<void> register(Map<String, dynamic> payload) async {
    await api.register(payload);
  }

  Future<void> refreshUser() async {
    user = await api.me();
    notifyListeners();
  }

  void replaceUser(AppUser next) {
    user = next;
    notifyListeners();
  }

  Future<void> logout({bool notify = true}) async {
    api.token = null;
    user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('agriassist_token');
    if (notify) notifyListeners();
  }
}
