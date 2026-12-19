# NusaInfo

Aplikasi informasi pengumuman sederhana yang dibuat dengan Flutter. Data pengumuman diambil dari API [JSONPlaceholder](https://jsonplaceholder.typicode.com) menggunakan package `http`.

## Fitur

- Menampilkan daftar pengumuman dari `GET /posts` dengan `FutureBuilder` dan `ListView.builder`.
- Memuat ulang data dengan `RefreshIndicator` dan tombol refresh di AppBar.
- Menampilkan detail pengumuman beserta komentar dari `GET /posts/{id}/comments`.
- Menambah pengumuman baru dengan form bervalidasi (`GlobalKey<FormState>`) dan mengirim data dengan `POST /posts` dan `jsonEncode()`.
- Menampilkan `SnackBar` setelah pengumuman berhasil dibuat.
- Mendeteksi koneksi internet. Saat offline, pengumuman disembunyikan dan layar "Tidak ada koneksi internet" muncul. Data dimuat ulang otomatis saat koneksi kembali.
- Pesan error dan tombol "Coba Lagi" saat permintaan gagal.
- Animasi transisi halaman, kartu yang muncul bertahap, dan efek tekan pada kartu.

## Struktur Folder

```
lib/
├── models/
│   └── post.dart
├── services/
│   └── post_service.dart
├── screens/
│   ├── home_screen.dart
│   ├── detail_screen.dart
│   └── add_post_screen.dart
└── main.dart
```

## Cara Menjalankan

1. Pastikan Flutter sudah terpasang dan `flutter doctor` tidak menunjukkan error.
2. Clone repository ini, lalu masuk ke foldernya:
   ```bash
   git clone https://github.com/USERNAME/nusa_info.git
   cd nusa_info
   ```
3. Unduh dependensi:
   ```bash
   flutter pub get
   ```
4. Jalankan aplikasi:
   ```bash
   flutter run -d windows
   ```
   Untuk emulator atau HP Android, gunakan `flutter run` tanpa `-d windows`.

## Catatan

- JSONPlaceholder hanya menyediakan teks contoh dalam bahasa Inggris. Agar sesuai dengan kebutuhan aplikasi, judul, isi, dan nama komentar diganti dengan teks Indonesia di sisi aplikasi. Data tetap diambil dari API.
- JSONPlaceholder adalah API tiruan. Pengumuman yang dikirim melalui form akan mendapat respons sukses, tetapi tidak disimpan di server, sehingga tidak muncul di daftar setelah dimuat ulang.

## Screenshot

### Halaman Utama
![Home](screenshots/home.png)

### Detail Pengumuman
![Detail](screenshots/detail.png)

### Tambah Pengumuman
![Tambah](screenshots/add_post.png)

### Pesan Error Saat Offline
![Offline](screenshots/offline.png)

### SnackBar Setelah Pengumuman Dibuat
![SnackBar](screenshots/snackbar.png)