import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/laporan_gps.dart';

class UploadService {
  /// Ganti dengan endpoint server HTTPS Anda (misal Cloudflare Worker / Webhook / API)
  static const String endpoint = 'https://httpbin.org/post';

  static Future<bool> kirimLaporan(LaporanGps laporan) async {
    final uri = Uri.parse(endpoint);
    final resp = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(laporan.toJson(includeFoto: true)),
    );
    return resp.statusCode == 200 || resp.statusCode == 201;
  }
}
