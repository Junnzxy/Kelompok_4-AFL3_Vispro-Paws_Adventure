import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Pembungkus shared_preferences (Bagian 3.2, NFR-DAT-01).
/// Data disimpan sebagai JSON per key; tiap repository punya key sendiri.
class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  /// Dipanggil sekali saat aplikasi start (di dependencies.dart).
  static Future<StorageService> create() async {
    return StorageService(await SharedPreferences.getInstance());
  }

  /// Membaca nilai JSON; null jika key belum pernah disimpan.
  Object? readJson(String key) {
    final raw = _prefs.getString(key);
    return raw == null ? null : jsonDecode(raw);
  }

  Future<void> writeJson(String key, Object value) {
    return _prefs.setString(key, jsonEncode(value));
  }
}
