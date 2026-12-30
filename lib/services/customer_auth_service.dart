import '../config/app_config.dart';
import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../models/customer.dart';
import 'lookup_service.dart';

class CustomerLoginResult {
  final String jwtToken;
  final String refreshToken;
  final String serviceUsername;
  final String customerId;
  final String customerName;

  CustomerLoginResult({
    required this.jwtToken,
    required this.refreshToken,
    required this.serviceUsername,
    required this.customerId,
    required this.customerName,
  });
}

class CustomerAuthService {
  CustomerAuthService(this._client);
  final ApiClient _client;

  Future<_ServiceToken> _bootstrapServiceToken() async {
    final username = AppConfig.instance.customerPortalServiceUsername;
    final password = AppConfig.instance.customerPortalServicePassword;
    if (username == null || username.isEmpty || password == null || password.isEmpty) {
      throw ApiException('Customer portal is not configured yet. Set it up in Settings.');
    }
    final resp = await _client.postRaw(
      'api/Login/{token}',
      body: {'Username': username, 'Password': password},
    );
    final jwt = (resp['JwtToken'] ?? resp['jwtToken'])?.toString() ?? '';
    final refresh = (resp['RefreshToken'] ?? resp['refreshToken'])?.toString() ?? '';
    if (jwt.isEmpty) {
      throw ApiException('Customer portal is temporarily unavailable. Try again later.');
    }
    return _ServiceToken(username: username, jwtToken: jwt, refreshToken: refresh);
  }

  Future<CustomerLoginResult> login({required String username, required String password}) async {
    final service = await _bootstrapServiceToken();
    final resp = await _client.getWithToken(
      'api/CustomerLogin/{token}',
      query: {'Username': username, 'Password': password},
      bearerToken: service.jwtToken,
    );
    final customer = Customer.fromJson(resp as Map<String, dynamic>);
    if (customer.customerId == null || customer.customerId!.isEmpty) {
      throw ApiException('Login succeeded but no customer record was returned.');
    }
    return CustomerLoginResult(
      jwtToken: service.jwtToken,
      refreshToken: service.refreshToken,
      serviceUsername: service.username,
      customerId: customer.customerId!,
      customerName: customer.name ?? username,
    );
  }

  Future<List<LookupOption>> serviceWarehouses() async {
    final service = await _bootstrapServiceToken();
    final data = await _client.getWithToken('api/GetWarehouse/{token}', bearerToken: service.jwtToken);
    return LookupService.parseWarehouses(data);
  }

  Future<void> requestPasswordResetOtp({required String username}) async {
    final service = await _bootstrapServiceToken();
    await _client.getWithToken(
      'api/ResetPasswordOTP/{token}',
      query: {'Username': username},
      bearerToken: service.jwtToken,
    );
  }

  Future<void> validateOtp({required String username, required String otp}) async {
    final service = await _bootstrapServiceToken();
    await _client.getWithToken(
      'api/ValidateOTP/{token}',
      query: {'Username': username, 'OTP': otp},
      bearerToken: service.jwtToken,
    );
  }

  Future<void> resetPassword({
    required String username,
    required String otp,
    required String newPassword,
  }) async {
    final service = await _bootstrapServiceToken();
    await _client.postWithToken(
      'api/ResetPassword/{token}',
      query: {'Username': username, 'OTP': otp, 'Password': newPassword},
      bearerToken: service.jwtToken,
    );
  }
}

class _ServiceToken {
  final String username;
  final String jwtToken;
  final String refreshToken;
  _ServiceToken({required this.username, required this.jwtToken, required this.refreshToken});
}
