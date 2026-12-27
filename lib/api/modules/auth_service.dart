import '../api_client.dart';

class AuthService {
  final ApiClient _client = ApiClient.instance;

  // 1. Login (Auto-saves JWT)
  Future<dynamic> login(String email, String password) async {
    try {
      final res = await _client.post(
        '/auth/login',
        authenticated: false,
        body: {
          'email': email,
          'password': password,
          'deviceInfo': 'BaishakheeMarketApp',
        },
      );
      final token = res is Map
          ? (res['accessToken'] ?? res['token'] ?? res['jwt'])
          : null;
      if (token is! String || token.trim().isEmpty) {
        throw const FormatException(
          'Login response did not include a session token.',
        );
      }
      await _client.setToken(token);
      return res;
    } on ApiException catch (e) {
      if (e.statusCode == 400) {
        throw const FormatException(
          'Invalid email or password (HTTP 400). Please check your credentials.',
        );
      }
      rethrow;
    }
  }

  // 2. Logout
  Future<dynamic> logout() async {
    try {
      return await _client.post('/auth/logout');
    } finally {
      await _client.clearToken();
    }
  }

  // 3. Refresh Token
  Future<dynamic> refreshToken(String refreshToken) async {
    return await _client.post(
      '/auth/refresh',
      authenticated: false,
      body: {'refreshToken': refreshToken},
    );
  }

  // 4. Forgot Password
  Future<dynamic> forgotPassword(String email) async {
    return await _client.post('/auth/forgot-password',
        authenticated: false, body: {'email': email});
  }

  // 5. Reset Password
  Future<dynamic> resetPassword(String token, String newPassword) async {
    return await _client.post(
      '/auth/reset-password',
      authenticated: false,
      body: {'token': token, 'newPassword': newPassword},
    );
  }

  // 6. Change Password
  Future<dynamic> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    return await _client.post(
      '/auth/change-password',
      body: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
  }

  // 7. Verify Cashier PIN
  Future<dynamic> verifyPin(String pin) async {
    return await _client.post('/auth/pin/verify', body: {'pin': pin});
  }

  // 8. Current User Profile
  Future<dynamic> getMe() async {
    return await _client.get('/auth/me');
  }

  // 9. Active Sessions
  Future<dynamic> getSessions() async {
    return await _client.get('/auth/sessions');
  }

  // 10. Revoke Session
  Future<dynamic> revokeSession(String sessionId) async {
    return await _client.delete('/auth/sessions/$sessionId');
  }

  Future<dynamic> forgotPasswordAlias(String email) =>
      _client.post('/auth/password/forgot',
          body: {'email': email}, authenticated: false);

  Future<dynamic> resetPasswordAlias(String token, String newPassword) =>
      _client.post('/auth/password/reset',
          body: {'token': token, 'newPassword': newPassword},
          authenticated: false);
}
