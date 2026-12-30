import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Session extends ChangeNotifier {
  static const _jwtKey = 'session.jwt';
  static const _refreshKey = 'session.refreshToken';
  static const _usernameKey = 'session.username';
  static const _userTypeKey = 'session.userType';
  static const _customerIdKey = 'session.customerId';
  static const _customerNameKey = 'session.customerName';
  static const _loginNameKey = 'session.loginName';

  String? jwtToken;
  String? refreshToken;
  String? username;
  String? loginName;

  String userType = 'internal';
  String? customerId;
  String? customerName;

  bool get isLoggedIn => jwtToken != null && jwtToken!.isNotEmpty;
  bool get isCustomer => userType == 'customer';

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    jwtToken = prefs.getString(_jwtKey);
    refreshToken = prefs.getString(_refreshKey);
    username = prefs.getString(_usernameKey);
    userType = prefs.getString(_userTypeKey) ?? 'internal';
    customerId = prefs.getString(_customerIdKey);
    customerName = prefs.getString(_customerNameKey);
    loginName = prefs.getString(_loginNameKey);
    notifyListeners();
  }

  Future<void> signIn({
    required String jwtToken,
    required String refreshToken,
    required String username,
    String userType = 'internal',
    String? customerId,
    String? customerName,
    String? loginName,
  }) async {
    this.jwtToken = jwtToken;
    this.refreshToken = refreshToken;
    this.username = username;
    this.userType = userType;
    this.customerId = customerId;
    this.customerName = customerName;
    this.loginName = loginName;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_jwtKey, jwtToken);
    await prefs.setString(_refreshKey, refreshToken);
    await prefs.setString(_usernameKey, username);
    await prefs.setString(_userTypeKey, userType);
    if (customerId != null) {
      await prefs.setString(_customerIdKey, customerId);
    } else {
      await prefs.remove(_customerIdKey);
    }
    if (loginName != null) {
      await prefs.setString(_loginNameKey, loginName);
    } else {
      await prefs.remove(_loginNameKey);
    }
    if (customerName != null) {
      await prefs.setString(_customerNameKey, customerName);
    } else {
      await prefs.remove(_customerNameKey);
    }
    notifyListeners();
  }

  Future<void> updateTokens({required String jwtToken, required String refreshToken}) async {
    this.jwtToken = jwtToken;
    this.refreshToken = refreshToken;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_jwtKey, jwtToken);
    await prefs.setString(_refreshKey, refreshToken);
    notifyListeners();
  }

  Future<void> signOut() async {
    jwtToken = null;
    refreshToken = null;
    username = null;
    userType = 'internal';
    customerId = null;
    customerName = null;
    loginName = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_jwtKey);
    await prefs.remove(_refreshKey);
    await prefs.remove(_usernameKey);
    await prefs.remove(_userTypeKey);
    await prefs.remove(_customerIdKey);
    await prefs.remove(_customerNameKey);
    await prefs.remove(_loginNameKey);
    notifyListeners();
  }
}
