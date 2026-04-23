import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiClient {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static GlobalKey<NavigatorState>? navigatorKey;
  
  /*
  -> iOS Simulators & Web browsers run directly on your host machine's network stack. 
  When they look for localhost, they are looking at your actual computer's localhost 
  where the FastAPI backend is running.
  
  -> Android Emulators run inside an isolated virtual router. 
  If you tell an Android emulator to connect to localhost, 
  it looks for a server running inside the phone emulator itself, not on your Mac.
  Google hardcodes 10.0.2.2 as a special alias that tells the Android emulator
  to route the traffic back out to the host machine's (your Mac's) localhost.
  */
  static String get _getBaseUrl {
    if (kIsWeb) return 'http://localhost:8000';
    if (Platform.isAndroid) {
    // Detect emulator vs real device
      const bool isEmulator = bool.fromEnvironment('IS_EMULATOR');

      if (isEmulator) {
        return 'http://10.0.2.2:8000'; // Android emulator
      } else {
        return 'http://192.168.1.181:8000'; // Your real phone
        // use ipconfig to get ip address
      }
    }
    return 'http://localhost:8000';
  }

  static final Dio _dio = Dio(BaseOptions(
    baseUrl: _getBaseUrl, // Backend base URL
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ))..interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Automatically inject the token safely into the header
        String? token = await _storage.read(key: 'jwt_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (DioException e, handler) async {
        // Global error logging
        print('API Error: ${e.response?.statusCode} - ${e.message}');
        
        // Handle 401 Unauthorized - Token expired or invalid
        if (e.response?.statusCode == 401) {
          // Clear the expired token
          await _storage.delete(key: 'jwt_token');
          
          // Redirect to Login page using the global navigator key
          if (navigatorKey?.currentState != null) {
            navigatorKey!.currentState!.pushNamedAndRemoveUntil('/', (route) => false);
          }
        }
        
        return handler.next(e);
      },
    ));

  // Expose the configured instance
  static Dio get instance => _dio;
}
