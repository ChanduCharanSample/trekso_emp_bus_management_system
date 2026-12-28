import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction around secure persistence of the current access token.
abstract class AuthStorageService {
  Future<void> saveToken(String token);

  Future<String?> readToken();

  Future<void> deleteToken();
}

/// Stores the Sanctum access token in platform secure storage.
///
/// Passwords are never stored, and tokens are never logged by this service.
class SecureAuthStorageService implements AuthStorageService {
  SecureAuthStorageService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _tokenKey = 'trekso_access_token';

  final FlutterSecureStorage _storage;

  @override
  Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  @override
  Future<String?> readToken() async {
    final String? token = await _storage.read(key: _tokenKey);
    if (token == null || token.trim().isEmpty) {
      return null;
    }
    return token;
  }

  @override
  Future<void> deleteToken() async {
    await _storage.delete(key: _tokenKey);
  }
}
