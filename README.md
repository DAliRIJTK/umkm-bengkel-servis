# BengkelKu (`umkm-bengkel-servis`)

Aplikasi kasir bengkel, pencatatan Work Order (WO), dan kontrol stok sparepart untuk bengkel motor independen yang dibangun dengan Flutter dan Dart. Data transaksi disimpan secara lokal dalam format JSON dengan penulisan atomik, sedangkan skema PostgreSQL tersedia untuk kebutuhan sinkronisasi server.

## Fitur Utama

1. **Antrean Servis & Status WO**
   Melacak motor dari status `menunggu` -> `dikerjakan` -> `selesai` -> `diambil` (atau `batal`), dilengkapi pencarian plat nomor/nama pelanggan/kode WO dan filter status.
2. **Buat WO & Item Awal**
   Mencatat nomor polisi, nama pemilik motor, keluhan atau catatan mekanik (maksimal 160 karakter), item jasa/sparepart awal, serta uang muka (DP) dalam satu formulir.
3. **Pelunasan Bertahap & Gerbang Pengambilan**
   Menghitung subtotal, DP, sisa tagihan, dan mencegah status berpindah ke `diambil` selama sisa tagihan belum lunas (`sisa > 0`).
4. **Katalog Jasa & Kontrol Stok Sparepart**
   Menambah item baru serta menambah atau mengurangi stok barang dengan pembaruan stok otomatis saat sparepart masuk ke WO. Perubahan katalog dan buka kembali WO `selesai` dilindungi PIN Admin.
5. **Rekap Kas Harian**
   Memfilter ringkasan pemasukan harian berdasarkan tanggal dan metode bayar (`Tunai`, `QRIS`, `Transfer`).
6. **Pemulihan Data Rusak & Pengamanan PIN**
   PIN Admin bawaan (`123456`) diverifikasi menggunakan PBKDF2-HMAC-SHA256 (10.000 iterasi dengan salt acak dan `constantTimeEquals`) plus `PinRateLimiter`. File JSON lokal ditulis lewat file sementara `.tmp` lalu di-rename agar tidak terpotong di tengah proses tulis, dan UI menyediakan opsi reset ke data demo jika file lokal rusak.

## Desain Arsitektur, Design System, & Mockup Layar

Semua diagram dan mockup dibuat menggunakan FigCraft pada file [design.figcraft](docs/design/design.figcraft) (3 halaman: Arsitektur & ERD, Design System, serta Alur UX & Mockup Layar).

### Arsitektur & Physical ERD

![Arsitektur dan ERD BengkelKu](docs/design/01-arsitektur-erd.png)

### Design System

![Design System BengkelKu](docs/design/02-design-system.png)

### Alur UX & Mockup Layar

![Alur UX dan Mockup Layar BengkelKu](docs/design/03-screens.png)

## Struktur Kode

```text
db/
  schema.sql                     # Skema PostgreSQL (katalog, work order, item WO, pembayaran)
lib/
  main.dart                      # Titik masuk aplikasi
  domain/
    pin_crypto.dart              # PBKDF2-HMAC-SHA256, constantTimeEquals, PinRateLimiter
    workshop_exceptions.dart     # Tipe error validasi & domain
    workshop_models.dart         # Entitas, enum status, & model ringkasan kas
    workshop_validators.dart     # Validasi plat nomor, catatan <= 160 char, batas int32
    order_state_machine.dart     # Aturan transisi status WO & gerbang pelunasan
    workshop_logic.dart          # Hitung tagihan, stok, & rekap kas harian
  data/
    workshop_seed.dart           # 8 item katalog jasa/sparepart & 5 WO simulasi (SRV-001..SRV-005)
    workshop_store.dart          # WorkshopStore, InMemoryWorkshopStore, JsonFileWorkshopStore
  state/
    workshop_controller.dart     # ChangeNotifier, antrean serial _enqueue, & gerbang PIN Admin
  ui/
    workshop_theme.dart          # Tema Light/Dark Material 3 & WorkshopColors
    workshop_shell.dart          # NavigationBar / NavigationRail adaptif & pemulihan JSON rusak
    widgets/
      workshop_badges.dart       # Badge status, lencana lunas, & InlineErrorBanner
      pin_dialog.dart            # Dialog verifikasi PIN Admin
    pages/
      queue_page.dart            # Daftar antrean servis, pencarian, & filter status
      new_order_sheet.dart       # Formulir WO baru + item awal + DP
      order_detail_sheet.dart    # Detail WO, tambah item, pembayaran, & transisi status
      catalog_page.dart          # Kelola jasa, sparepart, & penyesuaian stok
      cash_recap_page.dart       # Rekap pemasukan Tunai, QRIS, & Transfer per tanggal
      settings_page.dart         # Ubah PIN Admin, reset data demo, & info aplikasi
test/
  domain/
    pin_crypto_test.dart
    workshop_logic_test.dart
    edge_cases_test.dart
  state/
    workshop_controller_test.dart
  widget_test.dart
```

## Cara Menjalankan & Menguji

### 1. Menjalankan Tes Flutter (Lingkungan Offline / `.pub-cache` Lokal)

Proyek ini menyimpan paket dependensi lokal di `.pub-cache/` agar tetap bisa diuji tanpa akses internet. Jalankan perintah berikut di PowerShell dari direktori root proyek:

```powershell
$env:APPDATA = $env:TEMP
$env:LOCALAPPDATA = $env:TEMP
$env:PUB_CACHE = "$PWD\.pub-cache"

"C:\Program Files\flutter\bin\flutter.bat" pub get --offline
"C:\Program Files\flutter\bin\cache\dart-sdk\bin\dart.exe" --suppress-analytics format --output=none --set-exit-if-changed lib test
"C:\Program Files\flutter\bin\cache\dart-sdk\bin\dart.exe" --suppress-analytics analyze
"C:\Program Files\flutter\bin\flutter.bat" test --no-pub --suppress-analytics
```

Hasil verifikasi terakhir pada commit `8d4ffe2`:
- `dart format`: `Formatted 25 files (0 changed)`
- `dart analyze`: `No issues found!`
- `flutter test`: seluruh 21 kasus uji di 5 file test lulus (`All tests passed!`).

### 2. Menjalankan Aplikasi

```powershell
$env:PUB_CACHE = "$PWD\.pub-cache"
flutter run --no-pub
```

Data simulasi awal berisi 8 item katalog, 5 Work Order (`SRV-001` sampai `SRV-005`), dan PIN Admin bawaan `123456` (dapat diganti pada menu **Setelan**).

### 3. Blueprint Database PostgreSQL (Opsional)

Jika ingin menjalankan database relasional pendamping secara lokal dengan Docker:

1. Salin file contoh konfigurasi:
   ```powershell
   Copy-Item .env.example .env
   ```
2. Sesuaikan nilai kredensial di `.env`, lalu nyalakan container PostgreSQL 16:
   ```powershell
   docker compose up -d
   ```
   File [schema.sql](db/schema.sql) memuat definisi tabel dan batasan kolom (`note` maksimal 160 karakter, nilai rupiah bilangan bulat) yang selaras dengan validator di `lib/domain/`.
