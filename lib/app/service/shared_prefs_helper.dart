import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_storage/get_storage.dart';

class SharedPrefsHelper {
  SharedPrefsHelper._();

  static const _secureStorage = FlutterSecureStorage();
  static final _storage = GetStorage();

  /// Secure storage for tokens
  static Future<String> getString(String key) async {
    // Try secure storage first, fall back to GetStorage
    final secureValue = await _secureStorage.read(key: key);
    if (secureValue != null && secureValue.isNotEmpty) {
      return secureValue;
    }
    return _storage.read<String>(key) ?? '';
  }

  static Future<void> setString(String key, String value) async {
    await _secureStorage.write(key: key, value: value);
    // Also write to GetStorage as backup
    await _storage.write(key, value);
  }

  static Future<void> remove(String key) async {
    await _secureStorage.delete(key: key);
    await _storage.remove(key);
  }

  static Future<void> clearAll() async {
    await _secureStorage.deleteAll();
    await _storage.erase();
  }
}
