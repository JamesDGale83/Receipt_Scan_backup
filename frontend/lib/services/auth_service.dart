import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/api_client.dart';

class AuthService {
  final Dio _api = ApiClient.instance;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<bool> login(String username, String password) async {
    try {
      // Backend uses OAuth2 password flow, requiring form URL-encoded data
      final response = await _api.post(
        '/auth/login',
        options: Options(
          contentType: Headers.formUrlEncodedContentType
        ),
        data: {
          'username': username,
          'password': password,
        },
      );

      if (response.statusCode == 200) {
        final token = response.data['access_token'];
        if (token != null) {
          // Save the token securely
          await _storage.write(key: 'jwt_token', value: token);
          return true;
        }
      }
      return false;
    } catch (e) {
      print('Login error: $e');
      return false;
    }
  }

  Future<bool> register(String userName, String userMail, String userPass) async {
    try {
      final response = await _api.post(
        '/auth/register',
        data: {
          'userName': userName,
          'userMail': userMail,
          'userPass': userPass,
        },
      );

      // 201 Created is expected for successful registration
      return response.statusCode == 201;
    } catch (e) {
      print('Registration error: $e');
      return false;
    }
  }

  Future<void> logout() async {
    await _storage.delete(key: 'jwt_token');
  }

  Future<bool> isLoggedIn() async {
    return await _storage.read(key: 'jwt_token') != null;
  }

  Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      final response = await _api.get('/auth/me');
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Get profile error: $e');
      return null;
    }
  }

  Future<bool> updateSettings(double nationalAvg, bool isDark) async {
    try {
      final response = await _api.patch(
        '/auth/settings',
        data: {'national_avg': nationalAvg, 'dark_mode': isDark},
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Update settings error: $e');
      return false;
    }
  }
}
