# KamGPS HTTPS — Auto Kamera Depan + GPS + Halaman Laporan

Aplikasi web Flutter berbasis **HTTPS** yang langsung mengaktifkan **kamera depan** dan **GPS** ketika tautan dibuka pada HP dalam keadaan **online**, lalu merekam dan menampilkan laporan lengkap (foto, koordinat, waktu, status jaringan, peta mini, dan JSON).

## Cara Mengaktifkan Tautan HTTPS Otomatis di GitHub
1. Buat repository baru di GitHub (misal `kamgps-live`) dan unggah seluruh isi folder ini ke branch `main`.
2. Buka tab **Settings** → **Pages** pada repository GitHub Anda.
3. Pada bagian **Build and deployment** → **Source**, pilih **GitHub Actions**.
4. Buka tab **Actions** dan pastikan workflow **Deploy KamGPS HTTPS (GitHub Pages)** selesai berjalan hijau.
5. Tautan HTTPS Anda akan aktif di:
   `https://<username-github-anda>.github.io/<nama-repo>/`

## Alur Kerja Saat Tautan HTTPS Diklik di HP
1. Aplikasi mengecek status koneksi (`Online`).
2. **Kamera depan** (`CameraLensDirection.front`) dan **GPS** langsung diaktifkan otomatis.
3. Setelah koordinat GPS terkunci, aplikasi otomatis mengambil snapshot dan menyimpannya ke menu **Laporan** (serta mengirimkannya ke endpoint di `lib/services/upload_service.dart` jika sudah diisi server Anda).
4. Klik tombol **Laporan** di pojok kanan atas untuk melihat daftar laporan, detail foto, peta mini lokasi, tautan Google Maps, serta format JSON-nya.
