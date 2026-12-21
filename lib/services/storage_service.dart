import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const _key = 'kodo_transfer_history';

  static Future<List<Map<String, dynamic>>> history() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_key);

    if (data == null) return [];

    try {
      return List<Map<String, dynamic>>.from(
        (jsonDecode(data) as List).map(
          (e) => Map<String, dynamic>.from(e),
        ),
      );
    } catch (_) {
      return [];
    }
  }

  static Future<void> add({
    required String name,
    required int size,
    required bool received,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final items = await history();

    items.insert(0, {
      'name': name,
      'size': size,
      'received': received,
      'date': DateTime.now().toIso8601String(),
    });

    await prefs.setString(_key, jsonEncode(items.take(100).toList()));
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
