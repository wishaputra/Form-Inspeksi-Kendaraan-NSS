import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _autosaveKey = 'autosave_form_data';
  static const String _queueKey = 'offline_queue';

  // Menyimpan draf form (Autosave)
  static Future<void> saveDraft(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_autosaveKey, jsonEncode(data));
  }

  // Mengambil draf form
  static Future<Map<String, dynamic>?> loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final String? dataString = prefs.getString(_autosaveKey);
    if (dataString != null) {
      return jsonDecode(dataString);
    }
    return null;
  }

  // Menghapus draf form (setelah sukses submit)
  static Future<void> clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_autosaveKey);
  }

  // Menyimpan ke antrean offline
  static Future<void> addToQueue(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> queue = prefs.getStringList(_queueKey) ?? [];
    queue.add(jsonEncode(data));
    await prefs.setStringList(_queueKey, queue);
  }

  // Mengambil data antrean
  static Future<List<Map<String, dynamic>>> getQueue() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> queue = prefs.getStringList(_queueKey) ?? [];
    return queue.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
  }

  // Menghapus seluruh antrean (setelah sinkronisasi sukses)
  static Future<void> clearQueue() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_queueKey);
  }
}
