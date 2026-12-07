# PRODUCT REQUIREMENTS DOCUMENT (PRD)

## PlantCare v2.0 — Aplikasi Manajemen & Asisten Perawatan Tanaman Cerdas Siap Rilis Publik

**Versi Dokumen:** 2.0 (Pembaruan Rilis Publik)

**Platform Target:** Flutter (Android & iOS)

**Backend & Infrastruktur:** Supabase (Auth, PostgreSQL, Storage), Perenual API, Gemini Vision API

**Standar Arsitektur:** Clean Layered Architecture (`UI -> Provider -> Repository -> Service -> Data Source`)

**Lokasi Direktori Target:** `docs/input/PRD_PlantCare_v2_Production.md`

---

## 1. RINGKASAN EKSEKUTIF & VISI PRODUK

### 1.1 Latar Belakang
PlantCare v1.0 awalnya dibangun sebagai purwarupa akademik yang mendemonstrasikan arsitektur berlapis (*layered architecture*), integrasi REST API (Perenual), serta operasi CRUD dasar menggunakan Supabase dengan `student_id` statis. Untuk meluncurkan PlantCare ke khalayak umum di Google Play Store dan Apple App Store, aplikasi ini harus berevolusi menjadi ekosistem perawatan tanaman yang mendukung multi-pengguna (*multi-user*), otomatis, dan dilengkapi asisten berbasis AI.

### 1.2 Tujuan Produk
1. **Isolasi Multi-Pengguna & Keamanan:** Mengganti `student_id` statis dengan autentikasi pengguna (Supabase Auth) dan *Row Level Security* (RLS).
2. **Pengambilan Media Tanpa Hambatan:** Mengganti kolom input URL gambar manual dengan pengambilan foto langsung dari kamera atau galeri yang diunggah ke Supabase Storage.
3. **Otomatisasi Perawatan Proaktif:** Mengubah catatan penyiraman pasif menjadi notifikasi pengingat terjadwal dan linimasa jurnal perawatan lengkap (penyiraman, pemupukan, pemangkasan, ganti pot).
4. **Fitur Unggulan Pembeda (*Unique Selling Points*):** Menghadirkan Pemindai Tanaman & Penyakit AI (Gemini Vision API), Pengukur Cahaya Ruangan (*Ambient Light Meter*), Sinkronisasi Mode Offline, serta Kartu Tanaman yang Dapat Dibagikan (*Shareable Plant Card*).

### 1.3 Batasan Arsitektur Sistem (Wajib Dipatuhi oleh IDE)
* **State Management:** Wajib menggunakan `Provider` + `ChangeNotifier`. Dilarang keras melakukan panggilan HTTP atau kueri Supabase secara langsung di dalam `lib/screens/` atau `lib/widgets/`.
* **Alur Data:** `Screen/Widget -> Provider -> Repository -> Service -> External API / Supabase / Local Storage`.
* **Konsistensi Desain Visual:** Pertahankan identitas visual yang sudah ada (latar belakang `#F4F6F1`, hijau utama `#83A936`, teks gelap `#1C2718`, sudut kartu membulat `BorderRadius.circular(20)`).
* **Null Safety & Linting:** Terapkan *strict Dart null safety*, dan gunakan `.withValues(alpha: ...)` sebagai pengganti `.withOpacity()` yang sudah *deprecated*.

---

## 2. STRUKTUR DIREKTORI PROJECT TARGET

Saat mengimplementasikan fitur-fitur baru, patuhi dan kembangkan struktur direktori `lib/` yang sudah ada sebagai berikut:

```text
lib/
├── config/
│   ├── app_constants.dart          # Variabel environment (--dart-define), nama bucket, endpoint API
│   └── app_theme.dart              # Terpusat untuk warna, tipografi, dan tema kartu
├── models/
│   ├── my_plant_model.dart         # Diperbarui dengan user_id, next_watering_at, sunlight_req
│   ├── plant_api_model.dart        # Model spesies dari Perenual API
│   ├── care_log_model.dart         # Pengembangan dari watering_history_model (multi-aktivitas + foto)
│   ├── ai_scan_result_model.dart   # Model respons JSON terstruktur dari Gemini Vision API
│   └── user_profile_model.dart     # Preferensi pengguna, pengaturan notifikasi, avatar
├── services/
│   ├── auth_service.dart           # Supabase Auth (Email/Password, Google OAuth, Sesi)
│   ├── storage_service.dart        # Kompresi gambar & unggah ke Supabase Storage
│   ├── plant_api_service.dart      # Permintaan HTTP GET Perenual REST API
│   ├── ai_scanner_service.dart     # Analisis multimodal tanaman/penyakit via Gemini Vision API
│   ├── notification_service.dart   # Penjadwalan & pembatalan flutter_local_notifications
│   ├── light_sensor_service.dart   # Aliran data sensor cahaya bawaan perangkat (Lux)
│   └── local_cache_service.dart    # Penyimpanan lokal Hive untuk antrean baca/tulis offline
├── repositories/
│   ├── auth_repository.dart
│   ├── my_plant_repository.dart    # Logika sinkronisasi Cloud + Cache Offline
│   ├── plant_repository.dart
│   ├── care_log_repository.dart
│   └── ai_scanner_repository.dart
├── providers/
│   ├── auth_provider.dart          # Status autentikasi, sesi pengguna, flag onboarding
│   ├── my_plant_provider.dart      # CRUD Kebunku + pemicu jadwal notifikasi
│   ├── plant_provider.dart         # Status pencarian & filter katalog
│   ├── care_log_provider.dart      # Log linimasa & perbandingan foto pertumbuhan
│   ├── ai_scanner_provider.dart    # Pengambilan gambar, status loading, hasil diagnosis AI
│   └── sensor_provider.dart        # Meteran Lux real-time & kecocokan cahaya tanaman
├── screens/
│   ├── onboarding_screen.dart      # Carousel perkenalan 3 slide (khusus saat pertama kali dibuka)
│   ├── login_screen.dart           # Login Email/Password & Google Sign-In
│   ├── register_screen.dart        # Pendaftaran akun baru
│   ├── main_navigation_screen.dart # Pembungkus Bottom NavigationBar / Wide NavigationRail
│   ├── dashboard_view.dart         # Beranda utama (tugas siram hari ini, scan cepat, ringkasan kebun)
│   ├── plant_list_screen.dart      # Katalog Perenual + tombol cepat AI Scan
│   ├── plant_detail_screen.dart    # Detail tanaman API + tombol "Tambah ke Kebunku"
│   ├── my_garden_screen.dart       # Tanaman pribadi pengguna (Filter: Semua, Perlu Disiram, Sakit)
│   ├── my_plant_detail_screen.dart # Detail tanaman milik pengguna + Linimasa Perawatan + Share Card
│   ├── add_plant_screen.dart       # Form dengan pemilih Kamera/Galeri & interval jadwal siram
│   ├── edit_plant_screen.dart      # Edit detail tanaman & interval perawatan
│   ├── ai_scanner_screen.dart      # Antarmuka diagnosis tanaman & penyakit via Kamera/Galeri
│   ├── light_meter_screen.dart     # Pengukur Lux real-time & rekomendasi penempatan
│   └── profile_settings_screen.dart# Profil pengguna, pengaturan notifikasi, tombol keluar
├── widgets/
│   ├── custom_button.dart
│   ├── plant_card.dart
│   ├── status_badge.dart
│   ├── image_picker_box.dart       # Komponen pemilih Kamera/Galeri dengan pratinjau
│   ├── shareable_plant_card.dart   # Widget dibungkus RepaintBoundary untuk ekspor gambar
│   └── care_timeline_tile.dart     # Item linimasa untuk siram/pupuk/pangkas/foto
└── main.dart
```

---

## 3. SPESIFIKASI SKEMA DATABASE & MIGRASI SUPABASE

### 3.1 Tabel: `profiles`
Terhubung secara otomatis ke `auth.users` melalui *trigger* PostgreSQL saat pengguna mendaftar.
* `id` (`UUID`, Primary Key, merujuk ke `auth.users(id)` ON DELETE CASCADE)
* `full_name` (`TEXT`, NOT NULL)
* `avatar_url` (`TEXT`, boleh kosong)
* `default_reminder_hour` (`INT`, default `8` — pukul 08:00 pagi)
* `notifications_enabled` (`BOOLEAN`, default `true`)
* `created_at` (`TIMESTAMPTZ`, default `NOW()`)

### 3.2 Tabel: `my_plants` (Pembaruan dari v1.0)
* `id` (`BIGINT`, Primary Key, Identity)
* `user_id` (`UUID`, NOT NULL, merujuk ke `auth.users(id)` ON DELETE CASCADE) — *Menggantikan `student_id`*
* `plant_id` (`INT`, boleh kosong — `0` atau `NULL` jika tanaman input manual bukan dari API)
* `plant_name` (`TEXT`, NOT NULL)
* `species_name` (`TEXT`, boleh kosong)
* `watering_interval_days` (`INT`, NOT NULL, default `3`) — *Menggantikan jadwal teks agar kalkulasi tanggal akurat*
* `water_schedule_label` (`TEXT`, NOT NULL) — *contoh: "Setiap 3 Hari", "Regular"*
* `sunlight_requirement` (`TEXT`, default `'Indirect Light'`) — *Digunakan untuk pencocokan pada Light Meter*
* `last_watered_at` (`TIMESTAMPTZ`, NOT NULL, default `NOW()`)
* `next_watering_at` (`TIMESTAMPTZ`, NOT NULL) — *Dihitung otomatis dari `last_watered_at + watering_interval_days`*
* `health_status` (`TEXT`, NOT NULL, default `'Sehat'`) — *Pilihan nilai: `'Sehat'`, `'Perlu Perhatian'`, `'Sakit'`*
* `notes` (`TEXT`, boleh kosong)
* `image_url` (`TEXT`, NOT NULL) — *URL publik/signed dari Supabase Storage*
* `created_at` (`TIMESTAMPTZ`, default `NOW()`)

### 3.3 Tabel: `care_logs` (Pengembangan dari `watering_history`)
* `id` (`UUID`, Primary Key, default `gen_random_uuid()`)
* `plant_id` (`BIGINT`, NOT NULL, merujuk ke `my_plants(id)` ON DELETE CASCADE)
* `user_id` (`UUID`, NOT NULL, merujuk ke `auth.users(id)` ON DELETE CASCADE)
* `activity_type` (`TEXT`, NOT NULL) — *Nilai enum: `'WATERING'`, `'FERTILIZING'`, `'PRUNING'`, `'REPOTTING'`, `'PHOTO_UPDATE'`*
* `performed_at` (`TIMESTAMPTZ`, NOT NULL, default `NOW()`)
* `notes` (`TEXT`, boleh kosong)
* `photo_url` (`TEXT`, boleh kosong) — *Foto progres opsional untuk jurnal pertumbuhan*
* `created_at` (`TIMESTAMPTZ`, default `NOW()`)

### 3.4 Kebijakan Row Level Security (RLS)
Aktifkan RLS pada tabel `profiles`, `my_plants`, dan `care_logs`:
* Operasi `SELECT`, `INSERT`, `UPDATE`, `DELETE` hanya diizinkan apabila `auth.uid() = user_id` (atau `auth.uid() = id` pada tabel `profiles`).

### 3.5 Bucket Supabase Storage
1. **`plant-images` (Baca Publik, Tulis Terautentikasi):** Menyimpan foto profil tanaman milik pengguna (`{user_id}/{timestamp}.jpg`).
2. **`growth-logs` (Baca Publik, Tulis Terautentikasi):** Menyimpan foto perbandingan pertumbuhan pada linimasa (`{user_id}/{plant_id}/{timestamp}.jpg`).

---

## 4. SPESIFIKASI DETAIL FITUR

### MODUL 1: Autentikasi, Onboarding & Profil Pengguna
* **FR-1.1 Alur Onboarding:** Saat aplikasi pertama kali dibuka (dicek melalui `shared_preferences` dengan kunci `has_seen_onboarding`), tampilkan layar *onboarding* 3 halaman yang memperkenalkan: (1) Katalog Tanaman Cerdas & Pemindai AI, (2) Pengingat Penyiraman Otomatis, dan (3) Jurnal Pertumbuhan Kebun Pribadi.
* **FR-1.2 Autentikasi:** Mendukung pendaftaran dengan Email/Password, login Email/Password, Reset Password, serta Google Sign-In melalui `AuthService`. Simpan sesi login secara otomatis menggunakan fitur persistensi sesi bawaan Supabase.
* **FR-1.3 Layar Profil & Pengaturan:** Menampilkan avatar pengguna, nama lengkap, email, total koleksi tanaman, persentase tanaman sehat, sakelar (*toggle*) notifikasi harian, pemilih jam pengingat (misal pukul 07:00 pagi), serta tombol "Keluar (Logout)" lengkap dengan dialog konfirmasi.

### MODUL 2: Pengambilan Media Kamera/Galeri & Unggah Storage
* **FR-2.1 Komponen Pemilih Gambar (`ImagePickerBox`):** Mengganti `TextFormField` URL gambar pada `AddPlantScreen` dan `EditPlantScreen` dengan kartu unggah foto interaktif yang memunculkan Modal Bottom Sheet berisi dua pilihan: **Ambil Foto (Kamera)** dan **Pilih dari Galeri** menggunakan paket `image_picker`.
* **FR-2.2 Kompresi Gambar di Sisi Klien:** Sebelum diunggah, kompres ukuran gambar menggunakan `flutter_image_compress` (lebar maksimal `1080px`, kualitas `80%`) untuk menghemat kapasitas penyimpanan dan mempercepat proses unggah di jaringan seluler.
* **FR-2.3 Unggah ke Storage (`StorageService`):** Mengunggah file gambar terkompresi ke bucket Supabase Storage `plant-images` dan mengembalikan URL hasil unggahan untuk disimpan ke kolom `my_plants.image_url`. Tetap sediakan dukungan URL bawaan apabila pengguna menambahkan tanaman langsung dari `PlantDetailScreen` (otomatis terisi URL gambar dari Perenual API, dengan opsi menggantinya memakai kamera).

### MODUL 3: Notifikasi Penyiraman Otomatis & Linimasa Perawatan
* **FR-3.1 Penjadwalan Berbasis Interval:** Pada `AddPlantScreen` dan `EditPlantScreen`, sediakan pemilih frekuensi penyiraman yang terstruktur (`Setiap 1 Hari`, `2 Hari`, `3 Hari`, `5 Hari`, `7 Hari`, `14 Hari`, atau Jumlah Hari Kustom) yang mengisi nilai `watering_interval_days`.
* **FR-3.2 Notifikasi Push Lokal (`NotificationService`):**
  * Inisialisasi `flutter_local_notifications` dan `timezone` di dalam `main.dart`.
  * Setiap kali tanaman ditambahkan, diedit, atau ditandai sudah disiram, jadwalkan notifikasi lokal pada waktu `next_watering_at` (disesuaikan dengan `default_reminder_hour` pilihan pengguna).
  * Payload notifikasi wajib menyertakan `plant_id` agar ketika pengguna mengetuk notifikasi, aplikasi langsung membuka halaman `MyPlantDetailScreen` tanaman terkait.
  * Batalkan jadwal notifikasi berdasarkan ID (`plant.id.toInt()`) apabila tanaman dihapus oleh pengguna.
* **FR-3.3 Linimasa Perawatan Multi-Aktivitas (`CareLogProvider` & `MyPlantDetailScreen`):**
  * Tingkatkan `WateringHistoryScreen` menjadi Jurnal Perawatan terpadu di dalam `MyPlantDetailScreen`.
  * Sediakan tombol aksi cepat: **Siram (`WATERING`)**, **Beri Pupuk (`FERTILIZING`)**, **Pangkas (`PRUNING`)**, **Ganti Pot (`REPOTTING`)**, dan **Foto Progres (`PHOTO_UPDATE`)**.
  * Mencatat aktivitas `WATERING` akan otomatis memperbarui `my_plants.last_watered_at = NOW()`, menghitung ulang `next_watering_at`, dan menjadwalkan ulang notifikasi lokal.
  * Sertakan fitur **"Bandingkan Pertumbuhan" (Growth Comparison)** yang menampilkan foto awal tanaman berdampingan (*side-by-side*) dengan foto terbaru dari log `PHOTO_UPDATE`.

### MODUL 4: Pemindai Tanaman & Penyakit AI (Gemini Vision API)
* **FR-4.1 Pintu Masuk Pemindai:** Dapat diakses melalui tombol "Scan Tanaman" yang menonjol pada `DashboardView` dan `PlantListScreen`.
* **FR-4.2 Pengambilan Gambar & Analisis (`AiScannerService`):**
  * Pengguna mengambil foto tanaman atau daun yang bermasalah melalui kamera/galeri.
  * Kirim gambar berformat *base64* ke Gemini Vision API (`gemini-2.5-flash`) dengan *system prompt* ketat yang mewajibkan keluaran berformat JSON.
* **FR-4.3 Skema Output JSON Terstruktur (`AiScanResultModel`):**
  ```json
  {
    "is_plant": true,
    "common_name": "Monstera Deliciosa",
    "scientific_name": "Monstera deliciosa",
    "health_status": "Perlu Perhatian",
    "diagnosis_title": "Bercak Daun Bakteri / Kelebihan Air (Overwatering)",
    "symptoms_detected": "Ujung daun menguning dengan tepi cokelat lembap.",
    "treatment_steps": [
      "Kurangi frekuensi penyiraman dan pastikan lubang drainase pot lancar.",
      "Pangkas bagian daun yang menguning menggunakan gunting steril."
    ],
    "recommended_watering_days": 5,
    "sunlight_requirement": "Indirect Light"
  }
  ```
* **FR-4.4 Konversi Hasil ke Tindakan:**
  * Jika `is_plant == false`, tampilkan pesan ramah yang meminta pengguna memotret ulang objek tanaman.
  * Jika valid, tampilkan kartu hasil diagnosis beserta dua tombol aksi: **"Simpan ke Kebunku"** (otomatis membuka dan mengisi `AddPlantScreen` dengan foto hasil scan, nama tanaman, status kesehatan, dan rekomendasi hari siram) serta **"Perbarui Status Tanaman Saya"** (memperbarui kondisi tanaman yang sudah ada di `my_plants`).

### MODUL 5: Pengukur Cahaya Ruangan (Ambient Light Meter)
* **FR-5.1 Pengukuran Lux Real-Time (`LightSensorService`):** Gunakan paket `light` untuk membaca nilai intensitas cahaya sekitar (dalam satuan Lux) secara *real-time* dari sensor optik perangkat, lengkap dengan pesan informasi apabila perangkat pengguna tidak memiliki sensor cahaya bawaan.
* **FR-5.2 Evaluasi Kecocokan Tanaman (`LightMeterScreen`):**
  * Kategorikan pembacaan Lux: `< 500 Lux` (Cahaya Rendah / Low Light), `500 – 2.500 Lux` (Cahaya Tidak Langsung / Indirect Light), `2.500 – 10.000 Lux` (Cahaya Terang Tidak Langsung), `> 10.000 Lux` (Sinar Matahari Penuh / Full Sun).
  * Izinkan pengguna memilih salah satu tanaman miliknya dari `MyPlantProvider` dan tampilkan indikator kecocokan secara instan (*"Lokasi ini ideal untuk Monstera Anda"* atau *"Terlalu gelap, pindahkan lebih dekat ke jendela"*).

### MODUL 6: Penyimpanan Cache Offline & Sinkronisasi
* **FR-6.1 Persistensi Lokal (`LocalCacheService`):** Gunakan `hive_flutter` untuk menyimpan cache daftar `my_plants` dan riwayat `care_logs` terbaru secara lokal setiap kali data berhasil ditarik dari Supabase.
* **FR-6.2 Indikator Offline & Akses Baca:** Jika `connectivity_plus` mendeteksi tidak ada koneksi internet, tampilkan label indikator offline yang halus di bagian atas `MyGardenScreen` dan sajikan data dari cache lokal tanpa memunculkan layar error jaringan.
* **FR-6.3 Antrean Sinkronisasi Tertunda (*Pending Sync Queue*):** Izinkan pengguna mencatat aktivitas penyiraman saat offline; simpan tindakan tersebut ke antrean lokal Hive (`pending_sync_box`) dan sinkronkan secara otomatis ke Supabase begitu koneksi internet kembali terhubung.

### MODUL 7: Kartu Progres Tanaman untuk Media Sosial (*Shareable Plant Card*)
* **FR-7.1 Generator Kartu Visual (`ShareablePlantCard`):** Render kartu ringkasan estetik dengan watermark aplikasi yang memuat: Foto Tanaman, Nama Tanaman, Badge Status Kesehatan, Lama Perawatan (`DateTime.now().difference(createdAt).inDays` hari), Total Penyiraman Selesai, dan logo PlantCare.
* **FR-7.2 Ekspor Gambar & Berbagi Native:** Tangkap tampilan widget menjadi gambar resolusi tinggi menggunakan `RepaintBoundary` (`toImage(pixelRatio: 3.0)`), simpan ke direktori sementara, dan panggil `share_plus` (`Share.shareXFiles`) agar pengguna dapat langsung membagikannya ke WhatsApp, Instagram Story, atau media sosial lainnya.

---

## 5. DEPENDENSI PUBSPEC YANG DIBUTUHKAN

Tambahkan paket-paket berikut ke dalam `pubspec.yaml` dengan tetap mempertahankan dependensi yang sudah ada (`provider`, `http`, `supabase_flutter`):

```yaml
dependencies:
  flutter:
    sdk: flutter
  provider: ^6.1.2
  http: ^1.2.1
  supabase_flutter: ^2.5.6
  # Media & Penyimpanan
  image_picker: ^1.1.2
  flutter_image_compress: ^2.3.0
  # Notifikasi Lokal & Zona Waktu
  flutter_local_notifications: ^17.2.1
  timezone: ^0.9.4
  # Cache Offline & Konektivitas
  hive: ^2.2.3
  hive_flutter: ^1.1.0
  connectivity_plus: ^6.0.3
  shared_preferences: ^2.2.3
  # Sensor Perangkat & Fitur Berbagi
  light: ^3.0.1
  share_plus: ^9.0.0
  path_provider: ^2.1.3
  intl: ^0.19.0
```

---

## 6. KEAMANAN & KONFIGURASI ENVIRONMENT

1. **Larangan Hardcode Kredensial Rahasia:** Seluruh API key (`SUPABASE_URL`, `SUPABASE_ANON_KEY`, `PERENUAL_API_KEY`, `GEMINI_API_KEY`) wajib diakses melalui `String.fromEnvironment(...)` di dalam file `lib/config/app_constants.dart`.
2. **Izin Android (`AndroidManifest.xml`):**
   * `android.permission.CAMERA`
   * `android.permission.POST_NOTIFICATIONS`
   * `android.permission.SCHEDULE_EXACT_ALARM`
   * `android.permission.INTERNET`
   * `android.permission.ACCESS_NETWORK_STATE`
3. **Izin iOS (`Info.plist`):**
   * `NSCameraUsageDescription`
   * `NSPhotoLibraryUsageDescription`

---

## 7. TAHAPAN IMPLEMENTASI BERTAHAP (PANDUAN PROMPT UNTUK ANTIGRAVITY IDE)

Jalankan pengembangan secara berurutan di Antigravity IDE menggunakan *milestone* berikut agar kode tetap rapi dan terhindar dari *error* regresi:

* **Tahap 1 (Autentikasi & Migrasi Database):** Buat `AuthService`, `AuthProvider`, `LoginScreen`, `RegisterScreen`, dan `OnboardingScreen`. Perbarui `MyPlantModel` serta `MyPlantRepository` agar menggunakan `user_id` sebagai pengganti `student_id`.
* **Tahap 2 (Kamera & Supabase Storage):** Bangun `StorageService` dan komponen `ImagePickerBox`. Perbarui `AddPlantScreen` dan `EditPlantScreen` agar mengunggah foto terkompresi ke bucket `plant-images`.
* **Tahap 3 (Notifikasi & Jurnal Perawatan):** Implementasikan `NotificationService` dan kembangkan `WateringHistoryScreen` menjadi `MyPlantDetailScreen` dengan `CareLogProvider` multi-aktivitas serta fitur Perbandingan Foto Pertumbuhan.
* **Tahap 4 (AI Scanner & Light Meter):** Implementasikan `AiScannerService` (parsing JSON Gemini Vision), `AiScannerScreen`, `LightSensorService`, dan `LightMeterScreen`.
* **Tahap 5 (Sinkronisasi Offline & Share Card):** Tambahkan `LocalCacheService` (Hive + `connectivity_plus`) ke `MyPlantRepository`, buat widget `ShareablePlantCard` dengan `RepaintBoundary` + `share_plus`, lalu lakukan pengujian menyeluruh (*end-to-end testing*).