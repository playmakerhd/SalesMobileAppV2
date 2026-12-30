import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppConfig extends ChangeNotifier {
  AppConfig._();
  static final AppConfig instance = AppConfig._();

  static const _baseUrlKey = 'config.baseUrl';
  static const _licenseTokenKey = 'config.licenseToken';
  static const _useHttpsKey = 'config.useHttps';
  static const _customerPortalUserKey = 'config.customerPortalServiceUsername';
  static const _customerPortalPassKey = 'config.customerPortalServicePassword';

  String baseUrl = kReleaseMode ? 'powersoftrd.com/PowerSalesAPI/' : '10.0.2.2:5831/';
  String licenseToken = kReleaseMode ? '741258' : '900001';
  bool useHttps = true;

  static const currencyId = 'NGN';
  static const currencyExchangeRate = 1.0;

  String? customerPortalServiceUsername;
  String? customerPortalServicePassword;

  String get currencySymbol => '₦';

  Uri buildUri(String path, [Map<String, dynamic>? query]) {
    final scheme = useHttps ? 'https' : 'http';

    var normalizedBase = baseUrl.trim().replaceFirst(RegExp(r'^https?://'), '');
    if (normalizedBase.endsWith('/')) {
      normalizedBase = normalizedBase.substring(0, normalizedBase.length - 1);
    }
    final baseUri = Uri.parse('$scheme://$normalizedBase');

    final resolvedPath = path.replaceAll('{token}', licenseToken);
    final combinedPath =
        '${baseUri.path}/$resolvedPath'.replaceAll(RegExp(r'/{2,}'), '/');

    final cleanQuery = <String, String>{};
    query?.forEach((k, v) {
      if (v != null) cleanQuery[k] = v.toString();
    });

    return Uri(
      scheme: baseUri.scheme,
      host: baseUri.host,
      port: baseUri.hasPort ? baseUri.port : (scheme == 'https' ? 443 : 80),
      path: combinedPath,
      queryParameters: cleanQuery.isEmpty ? null : cleanQuery,
    );
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    baseUrl = prefs.getString(_baseUrlKey) ?? baseUrl;
    licenseToken = prefs.getString(_licenseTokenKey) ?? licenseToken;
    useHttps = prefs.getBool(_useHttpsKey) ?? useHttps;
    customerPortalServiceUsername = prefs.getString(_customerPortalUserKey) ?? customerPortalServiceUsername;
    customerPortalServicePassword = prefs.getString(_customerPortalPassKey) ?? customerPortalServicePassword;
    _deliveryWarehouses = {
      for (final key in prefs.getKeys().where((k) => k.startsWith(_deliveryWarehousePrefix)))
        key.substring(_deliveryWarehousePrefix.length): prefs.getString(key) ?? '',
    }..removeWhere((_, v) => v.isEmpty);
  }

  static const _deliveryWarehousePrefix = 'config.deliveryWarehouse.';
  Map<String, String> _deliveryWarehouses = {};

  String? get deliveryWarehouseId => _deliveryWarehouses[licenseToken];

  Future<void> saveDeliveryWarehouse(String? warehouseId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_deliveryWarehousePrefix$licenseToken';
    if (warehouseId == null || warehouseId.isEmpty) {
      _deliveryWarehouses.remove(licenseToken);
      await prefs.remove(key);
    } else {
      _deliveryWarehouses[licenseToken] = warehouseId;
      await prefs.setString(key, warehouseId);
    }
    notifyListeners();
  }

  Future<void> saveCustomerPortalServiceAccount({
    required String username,
    required String password,
  }) async {
    customerPortalServiceUsername = username;
    customerPortalServicePassword = password;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_customerPortalUserKey, username);
    await prefs.setString(_customerPortalPassKey, password);
    notifyListeners();
  }

  Future<void> save({
    required String baseUrl,
    required String licenseToken,
    required bool useHttps,
  }) async {
    this.baseUrl = baseUrl;
    this.licenseToken = licenseToken;
    this.useHttps = useHttps;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, baseUrl);
    await prefs.setString(_licenseTokenKey, licenseToken);
    await prefs.setBool(_useHttpsKey, useHttps);
    notifyListeners();
  }
}
