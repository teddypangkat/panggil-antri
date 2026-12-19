# Antri Warga (Panggil Antri)

Aplikasi Flutter untuk warung memanggil antrian pembeli: bunyi chime lalu suara TTS Bahasa Indonesia. Semua teks UI berbahasa Indonesia.

## Perintah

Selalu lewat `fvm` (Flutter dipin di `.fvmrc`, saat ini 3.47.8).

```bash
fvm flutter pub get
fvm flutter analyze          # harus 0 error/warning; 4 info prefer_initializing_formals sudah diketahui
fvm flutter test             # unit + widget test
fvm dart format lib test
fvm flutter run
fvm flutter build apk --debug
```

Build release (APK/AAB) hanya dijalankan kalau user memintanya secara eksplisit.

## Aturan produk

- **Mode antrian** (`QueueMode`):
  - `nomor`: pilih rentang 1-N, daftar nomor dibuat otomatis.
  - `atasNama`: hanya input nama, maksimal 40 karakter, spasi dirapikan. Nama bisa dihapus dengan geser ke kiri.
- **Rentang** (`QueueRange`): 10, 20, 100, 1000.
  - Jangan tambah atau ubah rentang tanpa diminta.
- **Aplikasi saat ini gratis**: `AppFeatures.subscriptions = false` (`lib/config/app_features.dart`). Semua rentang terbuka, tanpa gembok, paywall, atau catatan premium, dan `main.dart` memakai `DisabledSubscriptionService` (tidak konek ke Play Billing / App Store).
  - Kode langganan sengaja **tidak dihapus** (paywall, `StoreSubscriptionService`, produk billing) untuk dipakai lagi nanti. Jangan hapus tanpa diminta.
  - Gerbang rentang lewat `controller.isLocked(range)`, yang selalu false kalau `subscriptionsEnabled` false. Jangan cek `range.requiresSubscription` langsung di UI.
- **Langganan (kalau flag dinyalakan)**: paket bulanan dan tahunan lewat Google Play / App Store (`in_app_purchase`).
  - Gratis sampai `QueueRange.freeLimit = 20`; di atas itu `requiresSubscription`.
  - Kalau langganan tidak aktif, rentang premium otomatis turun ke 1-20 (`_enforcePremiumRange`).

## Alur layar

`main.dart` → `controller.init()` → `AntriApp` → `StartScreen` (pilih mode + rentang, tombol "Mulai Antrian") → push `QueueScreen` (daftar + tombol "Bunyi"; "Ganti Mode" = pop).

- `showPaywall()` mengembalikan `Future<bool>` (true = langganan aktif). Pemanggil yang menerapkan rentang yang tadi dipilih.
- Paywall sengaja tidak memakai SnackBar saat sukses, karena akan menutupi tombol CTA di bawah StartScreen.

## Arsitektur

- `lib/controllers/queue_controller.dart`: satu `ChangeNotifier` yang memegang semua state. UI memakai `ListenableBuilder`, tanpa package state management.
- Layanan di balik interface abstrak (ditukar dengan fake di test):
  - `QueueStore`: implementasinya `SharedPrefsQueueStore`.
  - `SubscriptionService`: implementasinya `StoreSubscriptionService`.
  - `AudioAnnouncer`: implementasinya `ChimeTtsAnnouncer`, dengan antrean serial lewat `SerialAudioQueue`.
- Cek suara Indonesia:
  - `AudioAnnouncer.checkVoice()` mengembalikan `VoiceStatus`: `ready` / `needsDownload` / `missing` / `unknown`.
  - Dicek saat app start dan setiap `AppLifecycleState.resumed` (observer di `AntriApp`). `VoiceWarning` tampil di kedua layar.
  - Tombol "Buka Pengaturan Suara" memakai MethodChannel `id.jontilo.panggil_antri_app/tts_settings`, yang ditangani di `MainActivity.kt` (khusus Android). iOS hanya menampilkan langkah manual.
  - Semua panggilan flutter_tts diberi timeout 5 detik: di Android, panggilan menunggu engine bind dan bisa menggantung selamanya kalau engine tidak ada.
- `lib/speech/call_speech.dart`: angka diucapkan dalam kata ("dua belas"), hanya sampai 1000. Kalau rentang di atas 1000 ditambah, `indonesianNumber` harus diperluas.
- `lib/theme/app_colors.dart`: token warna dari desain. Pakai `AppColors`, jangan hardcode warna baru.
  - Font desain (Mulish, Instrument Sans) belum di-bundle; saat ini memakai font sistem.

## Jebakan yang sudah pernah terjadi

- **Key penyimpanan**: `SharedPreferencesWithCache` memakai `allowList`. Key baru wajib ditambahkan ke `StoreKeys.all`, kalau tidak, operasi tulis akan throw.
- **API Play Billing**: di `in_app_purchase_android` 0.5.x, getter-nya `offerIdToken` (bukan `offerToken`) pada `SubscriptionOfferDetailsWrapper`. Utamakan `GooglePlayProductDetails.offerToken`.
- **Aset audio**: `assets/audio/` harus terdaftar di `pubspec.yaml`. `AssetSource('audio/chime.wav')` otomatis diberi prefix `assets/`.
- **Init tidak boleh macet**: `controller.init()` memberi timeout 8 detik dan menangkap error pada `subscription.initialize()`, supaya store yang bermasalah tidak menahan aplikasi saat dibuka.
- **Event langganan terlambat** (pending lalu lunas, perpanjangan) harus memanggil `notifyListeners()`, supaya gembok di chip ikut berubah.

## ID aplikasi dan produk

- Android `applicationId`/`namespace`: `id.jontilo.panggil_antri_app`. `MainActivity` ada di `android/app/src/main/kotlin/id/jontilo/panggil_antri_app/`.
- iOS/macOS bundle ID: `id.jontilo.panggilAntriApp` (Apple tidak mengizinkan underscore).
- Produk langganan (`lib/models/billing_products.dart`): `id.jontilo.panggil_antri_app.premium_monthly` dan `id.jontilo.panggil_antri_app.premium_yearly`. Harus sama persis dengan yang ada di Play Console / App Store Connect.
- Signing release Android masih memakai debug key (TODO sebelum publish).

## Batasan langganan (disengaja, local-first)

- Tidak ada validasi struk di server. Status disimpan lokal dengan `expiresAt` = waktu beli + periode (perkiraan, bukan tanggal asli dari store).
- **Android**: saat app dibuka dan online, `queryPastPurchases` menyegarkan status, atau menghapusnya kalau sudah tidak aktif.
- **iOS**: "Pulihkan pembelian" bisa membuka fitur dari langganan lama yang sudah habis.
- Tes pembelian sungguhan butuh app di jalur Internal testing Play Console + akun License testing. Build dari `flutter run` tidak bisa membeli.

## Test

- `test/fakes.dart` berisi:
  - `MemoryQueueStore`
  - `FakeSubscriptionService` (`purchaseSucceeds`, `emit()`)
  - `ImmediateAnnouncer`
  - `GatedAnnouncer`
- `QueueController` di test default-nya mengikuti `AppFeatures.subscriptions` (gratis). Test langganan memberi `subscriptionsEnabled: true` (lihat `pumpApp(tester, subscriptionsEnabled: true)`).
- Widget test mulai dari StartScreen. Gunakan key:
  - Halaman awal: `btn-mulai-antrian`, `card-nomor`, `card-nama`, `range-<max>`.
  - Halaman antrian: `btn-ganti-mode`, `tile-<id>`, `dismiss-<id>`, `last-called-value`, `premium-note`.
- Layar test default 800x600 dan `ListView` bersifat lazy, jadi item jauh di bawah tidak ter-render. Cek lewat `controller.items` atau scroll dulu.
- Font test (Ahem) menggambar teks tombol sebagai kotak dan lebih lebar dari font asli. Jangan menilai lebar layout dari golden/screenshot test.
