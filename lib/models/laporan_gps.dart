import 'dart:convert';

class LaporanGps {
  final String id;
  final String namaFile;
  final String fotoBase64;
  final double latitude;
  final double longitude;
  final double akurasi;
  final String statusJaringan;
  final String userAgent;
  final DateTime waktu;
  final bool terkirimServer;

  LaporanGps({
    required this.id,
    required this.namaFile,
    required this.fotoBase64,
    required this.latitude,
    required this.longitude,
    required this.akurasi,
    required this.statusJaringan,
    required this.userAgent,
    required this.waktu,
    this.terkirimServer = false,
  });

  LaporanGps copyWith({bool? terkirimServer}) => LaporanGps(
        id: id,
        namaFile: namaFile,
        fotoBase64: fotoBase64,
        latitude: latitude,
        longitude: longitude,
        akurasi: akurasi,
        statusJaringan: statusJaringan,
        userAgent: userAgent,
        waktu: waktu,
        terkirimServer: terkirimServer ?? this.terkirimServer,
      );

  Map<String, dynamic> toJson({bool includeFoto = true}) => {
        'id': id,
        'nama_file': namaFile,
        if (includeFoto) 'foto_base64': fotoBase64,
        'latitude': latitude,
        'longitude': longitude,
        'google_maps_url': 'https://www.google.com/maps?q=$latitude,$longitude',
        'akurasi_m': akurasi,
        'status_jaringan': statusJaringan,
        'perangkat': userAgent,
        'waktu': waktu.toIso8601String(),
        'terkirim_server': terkirimServer,
      };

  static LaporanGps fromJson(Map<String, dynamic> j) => LaporanGps(
        id: j['id'] ?? '',
        namaFile: j['nama_file'] ?? '',
        fotoBase64: j['foto_base64'] ?? '',
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
        akurasi: (j['akurasi_m'] as num).toDouble(),
        statusJaringan: j['status_jaringan'] ?? 'Online',
        userAgent: j['perangkat'] ?? '-',
        waktu: DateTime.parse(j['waktu']),
        terkirimServer: j['terkirim_server'] == true,
      );

  String toJsonString({bool includeFoto = true}) =>
      jsonEncode(toJson(includeFoto: includeFoto));
}
