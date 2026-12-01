import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/laporan_gps.dart';
import '../services/laporan_service.dart';
import '../services/upload_service.dart';

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  List<LaporanGps> _items = [];
  String _jsonRingkas = '[]';
  bool _loading = true;
  bool _modeJson = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _loading = true);
    final list = await LaporanService.muatSemua();
    final jsonStr = await LaporanService.exportJsonRingkas();
    if (!mounted) return;
    setState(() {
      _items = list;
      _jsonRingkas = jsonStr;
      _loading = false;
    });
  }

  Future<void> _kirimUlang(LaporanGps item) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Mengirim laporan ${item.namaFile}…')),
    );
    try {
      final ok = await UploadService.kirimLaporan(item);
      if (ok) {
        await LaporanService.tandaiTerkirim(item.id);
        await _muat();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan terkirim ke server ✅')),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengirim laporan.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  void _bukaDetail(LaporanGps item) {
    final bytes =
        item.fotoBase64.isNotEmpty ? base64Decode(item.fotoBase64) : null;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        maxChildSize: 0.95,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Detail Laporan • ${item.namaFile}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (bytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(bytes, height: 240, fit: BoxFit.cover),
              ),
            const SizedBox(height: 12),
            Text(
                'Koordinat GPS : ${item.latitude.toStringAsFixed(6)}, ${item.longitude.toStringAsFixed(6)}'),
            Text('Akurasi       : ±${item.akurasi.toStringAsFixed(1)} meter'),
            Text('Waktu         : ${item.waktu.toLocal()}'),
            Text('Koneksi       : ${item.statusJaringan}'),
            Text(
                'Status Kirim  : ${item.terkirimServer ? "Terkirim ✅" : "Tersimpan Lokal"}'),
            const SizedBox(height: 8),
            SelectableText(
              'Link Google Maps: https://www.google.com/maps?q=${item.latitude},${item.longitude}',
              style: const TextStyle(color: Colors.blue, fontSize: 12),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: LatLng(item.latitude, item.longitude),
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
                          point: LatLng(item.latitude, item.longitude),
                          width: 40,
                          height: 40,
                          child: const Icon(Icons.location_pin,
                              color: Colors.red, size: 40),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Laporan GPS & Kamera (${_items.length})'),
        actions: [
          IconButton(
            tooltip: _modeJson ? 'Mode Kartu' : 'Lihat JSON Laporan',
            icon: Icon(_modeJson ? Icons.view_list : Icons.data_object),
            onPressed: () => setState(() => _modeJson = !_modeJson),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _modeJson
              ? Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Data JSON Laporan',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              Clipboard.setData(
                                  ClipboardData(text: _jsonRingkas));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('JSON laporan disalin')),
                              );
                            },
                            icon: const Icon(Icons.copy, size: 18),
                            label: const Text('Salin JSON'),
                          ),
                        ],
                      ),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade900,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: SingleChildScrollView(
                            child: SelectableText(
                              _jsonRingkas,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                                color: Colors.greenAccent,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : _items.isEmpty
                  ? const Center(child: Text('Belum ada laporan terekam.'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, idx) {
                        final item = _items[idx];
                        final bytes = item.fotoBase64.isNotEmpty
                            ? base64Decode(item.fotoBase64)
                            : null;
                        return Card(
                          child: ListTile(
                            onTap: () => _bukaDetail(item),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: bytes != null
                                  ? Image.memory(bytes,
                                      width: 56, height: 56, fit: BoxFit.cover)
                                  : const SizedBox(
                                      width: 56,
                                      height: 56,
                                      child: Icon(Icons.photo_camera_front),
                                    ),
                            ),
                            title: Text(
                              '${item.latitude.toStringAsFixed(5)}, ${item.longitude.toStringAsFixed(5)}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              '${item.waktu.toLocal().toString().split('.').first} (±${item.akurasi.toStringAsFixed(0)}m)\n'
                              '${item.terkirimServer ? "Terkirim Server ✅" : "Lokal (${item.statusJaringan})"}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Kirim ke Server',
                                  icon: Icon(
                                    Icons.cloud_upload,
                                    color: item.terkirimServer
                                        ? Colors.green
                                        : Colors.blue,
                                  ),
                                  onPressed: () => _kirimUlang(item),
                                ),
                                IconButton(
                                  tooltip: 'Hapus',
                                  icon: const Icon(Icons.delete_outline,
                                      color: Colors.red),
                                  onPressed: () async {
                                    await LaporanService.hapus(item.id);
                                    await _muat();
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
