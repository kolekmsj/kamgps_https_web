import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/laporan_gps.dart';

class LaporanService {
  static const String _storageKey = 'kamgps_laporan_list_v1';

  static Future<List<LaporanGps>> muatSemua() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.trim().isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => LaporanGps.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> simpanLaporan(LaporanGps item) async {
    final list = await muatSemua();
    list.insert(0, item);
    if (list.length > 30) {
      list.removeRange(30, list.length);
    }
    await _tulis(list);
  }

  static Future<void> tandaiTerkirim(String id) async {
    final list = await muatSemua();
    final updated = list
        .map((e) => e.id == id ? e.copyWith(terkirimServer: true) : e)
        .toList();
    await _tulis(updated);
  }

  static Future<void> hapus(String id) async {
    final list = await muatSemua();
    list.removeWhere((e) => e.id == id);
    await _tulis(list);
  }

  static Future<void> _tulis(List<LaporanGps> list) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(list.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, raw);
  }

  static Future<String> exportJsonRingkas() async {
    final list = await muatSemua();
    final mapped = list.map((e) => e.toJson(includeFoto: false)).toList();
    return const JsonEncoder.withIndent('  ').convert(mapped);
  }
}
