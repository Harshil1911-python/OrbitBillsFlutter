import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import '../models/user.dart';
import '../utils/constants.dart';
import 'database_service.dart';

class AuthService extends ChangeNotifier {
  AppUser? _user;
  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;
  String get role => _user?.role ?? '';
  bool get isMaster =>
      (_user?.email.toLowerCase() ?? '') ==
      AppConstants.masterEmail.toLowerCase();

  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('ts_session');
    if (raw == null) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _user = AppUser(
        id: map['id'] as int?,
        name: map['name'] as String? ?? '',
        email: map['email'] as String? ?? '',
        role: map['role'] as String? ?? '',
        passwordHash: '',
        salt: '',
      );
      notifyListeners();
    } catch (_) {}
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final user = await DatabaseService.instance.login(email, password);
    if (user == null) {
      return {'ok': false, 'error': 'Incorrect email or password.'};
    }
    _user = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'ts_session',
        jsonEncode({
          'id': user.id,
          'name': user.name,
          'email': user.email,
          'role': user.role,
          'signedInAt': DateTime.now().millisecondsSinceEpoch,
        }));
    notifyListeners();
    return {
      'ok': true,
      'role': user.role,
      'name': user.name,
      'email': user.email,
      'uniform': isMaster,
    };
  }

  Future<void> logout() async {
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('ts_session');
    notifyListeners();
  }
}
