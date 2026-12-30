import '../core/api_client.dart';
import '../core/api_exception.dart';

class LoginResult {
  final String jwtToken;
  final String refreshToken;
  final String username;
  LoginResult({required this.jwtToken, required this.refreshToken, required this.username});
}

class AuthService {
  AuthService(this._client);
  final ApiClient _client;

  Future<LoginResult> login({required String username, required String password}) async {
    final resp = await _client.postRaw(
      'api/Login/{token}',
      body: {'Username': username, 'Password': password},
    );
    final data = (resp['Data'] ?? resp['data']) as Map<String, dynamic>?;
    final jwtToken = (resp['JwtToken'] ?? resp['jwtToken'])?.toString() ?? '';
    final refreshToken = (resp['RefreshToken'] ?? resp['refreshToken'])?.toString() ?? '';
    if (jwtToken.isEmpty) {
      throw ApiException('Login succeeded but no access token was returned.', statusCode: 200);
    }
    return LoginResult(
      jwtToken: jwtToken,
      refreshToken: refreshToken,
      username: (data?['UserName'] ?? data?['userName'])?.toString() ?? username,
    );
  }
}
