# Flutter API Communication with Dio

This document explains how the **ReceiptScan** mobile app communicates with the FastAPI backend using the `Dio` HTTP client. The implementation is centralized in `lib/core/api_client.dart` to ensure consistent security, error handling, and environment-aware configurations.

## 🏗️ The Singleton Pattern

The `ApiClient` class exposes a configured `Dio` singleton named `instance`. This ensures that all requests share the same configuration, base URL, and interceptors across all services (`AuthService`, `ReceiptService`, etc.).

```dart
final Dio _api = ApiClient.instance;
```

## 🌐 Dynamic Base URL Resolution

Because mobile emulators (specifically Android) operate on isolated network stacks, the `ApiClient` dynamically resolves the backend address based on the current platform:

- **Web / iOS Simulators**: Connect directly to `localhost:8000`.
- **Android Emulators**: Connect to `10.0.2.2:8000` (Google's alias for the host machine).
- **Production**: (Placeholder) Will point to the cloud deployment URL.

## 🛡️ Interceptors & Secure Storage

Dio's `InterceptorsWrapper` automate two critical cross-cutting concerns:

### 1. Automatic JWT Injection (`onRequest`)
Before every outgoing request, the interceptor checks the `FlutterSecureStorage` (Keychain/Keystore) for a `jwt_token`. If found, it automatically adds it to the request header.

```dart
// Code Logic
String? token = await _storage.read(key: 'jwt_token');
if (token != null) {
  options.headers['Authorization'] = 'Bearer $token'; // Bearer token support
}
```

### 2. Global "401 Unauthorized" Handling (`onError`)
If any API request fails with a `401` status code (indicating an expired or invalid session), the app-wide error interceptor performs a "Force Logout":
- **Clear Token**: Deletes the invalid JWT from secure storage.
- **Redirect**: Uses a global `navigatorKey` to push the user back to the **Login screen**, clearing the navigation stack.

## ⏱️ Reliability Settings

The Dio instance is configured with standardized timeouts to prevent the app from hanging on poor network connections:
- **Connect Timeout**: 10 seconds.
- **Receive Timeout**: 10 seconds.

## 📖 Usage in Services

Instead of initializing Dio inside individual files, we inject the `ApiClient.instance` into our service classes. Example:

```dart
class ReceiptService {
  final Dio _api = ApiClient.instance;

  Future<void> getReceipts() async {
    final response = await _api.get('/receipts/');
    // Handle response...
  }
}
```
