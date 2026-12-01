import 'dart:convert';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../models/laporan_gps.dart';
import '../services/laporan_service.dart';
import '../services/upload_service.dart';
import '../services/web_helper.dart';
import 'laporan_page.dart';

class HomePage extends StatefulWidget {
  final List<CameraDescription> cameras;
  const HomePage({super.key, required this.cameras});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  CameraController? _controller;
  Position? _pos;
  Uint8List? _fotoBytes;
  LaporanGps? _laporanTerakhir;

  bool _isOnline = true;
  bool _busy = false;
  bool _autoCaptured = false;
  int _totalLaporan = 0;
  String _status = 'Memeriksa koneksi internet…';

  @override
  void initState() {
    super.initState();
    _isOnline = WebHelper.isOnline;
    WebHelper.listenOnline((online) {
      if (!mounted) return;
      setState(() => _isOnline = online);
      if (online && _controller == null) {
        _inisialisasiOtomatis();
      }
    });
    _muatJumlahLaporan();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _inisialisasiOtomatis();
    });
  }

  Future<void> _muatJumlahLaporan() async {
    final list = await LaporanService.muatSemua();
    if (mounted) {
      setState(() => _totalLaporan = list.length);
    }
  }

  Future<void> _inisialisasiOtomatis() async {
    if (!_isOnline) {
      setState(() {
        _status = 'HP sedang Offline. Aktifkan internet lalu klik Muat Ulang.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _status = 'Online ✅ Mengaktifkan kamera depan & GPS otomatis…';
    });

    // 1. Aktifkan Kamera Depan (Front Camera)
    try {
      final available = widget.cameras.isNotEmpty
          ? widget.cameras
          : await availableCameras();

      if (available.isEmpty) {
        setState(() {
          _status = 'Kamera tidak terdeteksi di perangkat.';
          _busy = false;
        });
        return;
      }

      final frontCam = available.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => available.first,
      );

      await _controller?.dispose();
      _controller = CameraController(
        frontCam,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await _controller!.initialize();
      if (mounted) setState(() {});
    } catch (e) {
      setState(() {
        _status = 'Izin kamera depan dibutuhkan atau ditolak: $e';
        _busy = false;
      });
      return;
    }

    // 2. Aktifkan Lokasi GPS
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        setState(() {
          _status = 'Kamera depan aktif ✅, namun izin GPS ditolak.';
          _busy = false;
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      if (!mounted) return;
      setState(() {
        _pos = pos;
        _status =
            'Kamera Depan & GPS Aktif ✅ (${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)})';
        _busy = false;
      });

      // 3. Otomatis ambil snapshot & buat laporan begitu kamera depan + GPS siap
      if (!_autoCaptured) {
        _autoCaptured = true;
        await Future.delayed(const Duration(milliseconds: 700));
        await _rekamLaporan(otomatis: true);
      }
    } catch (e) {
      setState(() {
        _status = 'Kamera depan aktif ✅, gagal ambil koordinat GPS: $e';
        _busy = false;
      });
    }
  }

  Future<void> _rekamLaporan({bool otomatis = false}) async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (_pos == null) {
      setState(() => _status = 'Menunggu kunci koordinat GPS…');
      return;
    }

    setState(() {
      _busy = true;
      _status = otomatis
          ? 'Merekam laporan otomatis (Kamera Depan + GPS)…'
          : 'Merekam laporan baru…';
    });

    try {
      final xfile = await _controller!.takePicture();
      final bytes = await xfile.readAsBytes();
      final ts = DateTime.now().millisecondsSinceEpoch;
      final namaFile = 'FRONT_GPS_$ts.jpg';

      final laporan = LaporanGps(
        id: ts.toString(),
        namaFile: namaFile,
        fotoBase64: base64Encode(bytes),
        latitude: _pos!.latitude,
        longitude: _pos!.longitude,
        akurasi: _pos!.accuracy,
        statusJaringan: _isOnline ? 'Online (HTTPS)' : 'Offline',
        userAgent: WebHelper.userAgent,
        waktu: DateTime.now(),
        terkirimServer: false,
      );

      await LaporanService.simpanLaporan(laporan);

      bool terkirim = false;
      if (_isOnline) {
        try {
          terkirim = await UploadService.kirimLaporan(laporan);
          if (terkirim) {
            await LaporanService.tandaiTerkirim(laporan.id);
          }
        } catch (_) {}
      }

      final semua = await LaporanService.muatSemua();
      if (!mounted) return;

      setState(() {
        _fotoBytes = bytes;
        _laporanTerakhir = laporan.copyWith(terkirimServer: terkirim);
        _totalLaporan = semua.length;
        _status = terkirim
            ? 'Laporan terekam & terkirim ke server ✅'
            : 'Laporan tersimpan di perangkat ✅';
        _busy = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Gagal merekam laporan: $e';
        _busy = false;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kameraSiap = _controller != null && _controller!.value.isInitialized;

    return Scaffold(
      appBar: AppBar(
        title: const Text('KamGPS Live'),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: _isOnline ? Colors.green.shade100 : Colors.red.shade100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Text(
                _isOnline ? 'ONLINE' : 'OFFLINE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: _isOnline ? Colors.green.shade900 : Colors.red.shade900,
                ),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LaporanPage()),
              );
              _muatJumlahLaporan();
            },
            icon: const Icon(Icons.assignment),
            label: Text('Laporan ($_totalLaporan)'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(_status, style: const TextStyle(fontSize: 13)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _busy ? null : _inisialisasiOtomatis,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Muat Ulang Kamera & GPS'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: (_busy || !kameraSiap || _pos == null)
                        ? null
                        : () => _rekamLaporan(otomatis: false),
                    icon: const Icon(Icons.camera_front),
                    label: const Text('Rekam Laporan'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (kameraSiap)
              Expanded(
                flex: 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraPreview(_controller!),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'KAMERA DEPAN AKTIF',
                            style: TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_fotoBytes != null) ...[
              const SizedBox(height: 6),
              SizedBox(
                height: 92,
                child: Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(_fotoBytes!,
                          width: 56, height: 56, fit: BoxFit.cover),
                    ),
                    title: Text(
                      _laporanTerakhir?.namaFile ?? 'Snapshot Terbaru',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      _pos != null
                          ? 'GPS: ${_pos!.latitude.toStringAsFixed(5)}, ${_pos!.longitude.toStringAsFixed(5)}'
                          : 'GPS menunggu…',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const LaporanPage()),
                        );
                        _muatJumlahLaporan();
                      },
                      child: const Text('Lihat Laporan'),
                    ),
                  ),
                ),
              ),
            ],
            if (_pos != null) ...[
              const SizedBox(height: 6),
              Expanded(
                flex: 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: LatLng(_pos!.latitude, _pos!.longitude),
                      initialZoom: 16,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'id.kamgps.web',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(_pos!.latitude, _pos!.longitude),
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.location_pin,
                              color: Colors.red,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
